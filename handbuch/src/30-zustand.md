# 30 · Zustand: Eingaben, Tabs, Verlauf, Favoriten, Persistenz
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: U2, U3, U4, P3
Verbindlich: [`spec/03-zustand.md`](../../spec/03-zustand.md) (STATE-001 bis STATE-039), [ADR-0004](../../adr/ADR-0004-identitaet-zustand-persistenz.md), [ADR-0038](../../adr/ADR-0038-tabs-vorschau.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), [ADR-0041](../../adr/ADR-0041-review-r3-korrekturen.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Dieses Kapitel erklärt, wo die Eingaben einer Nutzerin leben, wie sie gespeichert werden und warum sie nach einem
Neustart wieder da sind. Du lernst die vier Arten von Zustand kennen (Eingaben, Tabs, Verlauf, Favoriten), den
kleinen Speicher-Port `KeyValueStore`, das Schlüsselschema `v1/<bereich>/…` und das Datensatzformat `{v, data}`.
Danach kannst du erklären, warum es kein großes JSON gibt, warum ein Tab über seine ID und nicht über seine
Position angesprochen wird, wann ein Verlaufseintrag entsteht und warum es keinen Speicher für Geheimnisse gibt.
Die Felder und ihre Prüfung erklärt [Kapitel 13](13-feldmodell.md). Die Fehlerbehandlung
folgt in [Kapitel 40](40-fehler.md), die Navigation und die Links in [Kapitel 35](35-navigation.md), das
Tool-Modell in [Kapitel 12](12-tool-modell.md).

## 1. Was „Zustand“ hier bedeutet
„Zustand“ ist alles, was sich die App merken muss, damit sich die Nutzerin nicht wiederholen muss. Im Prototyp sind
das vier Dinge, und jedes hat einen eigenen Besitzer:

| Zustand | Was gemerkt wird | Besitzer (Datei in `gcw_app/lib/`) | Wo gespeichert |
|---|---|---|---|
| Eingaben einer Tool-Seite | Texte, Zahlen, Auswahl, Modus, Koordinatenformat | [`ToolForm`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_form.dart) | im Tab-Datensatz |
| Tabs | offene Tools mit ihren Eingaben, aktiver Tab, Vorschau | [`TabsController`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tabs_controller.dart) | `v1/tabs/…` |
| Verlauf | gespeicherte Stände zum Wiederöffnen | [`HistoryStore`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/history.dart) | `v1/history/index`, `v1/history/<id>` ([STATE-038](../../spec/03-zustand.md)) |
| Favoriten | Menge von Tool-IDs | [`FavoritesStore`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/favorites.dart) | `v1/favorites` |

Dazu kommen kleine Einstellungen (Sprache, Theme, Schriftstufe, Standard-Koordinatenformat) unter `v1/settings/…`.
Alle vier Besitzer sprechen den Speicher nur über die Schnittstelle `KeyValueStore` an (Abschnitt 4). Kein Tool
weiß, dass es gespeichert wird: Das Tool liefert Definition und Logik, die App kümmert sich um das Merken. Das ist
der Kern von T1 und U2: Ein neues Tool bringt automatisch Tabs, Verlauf und Neustart-Festigkeit mit, ohne eine
Zeile Speichercode.

Zwei Begriffe vorab, weil sie in diesem Kapitel oft vorkommen:

- **`ChangeNotifier`** ist eine Flutter-Klasse für „ich kann melden, dass ich mich geändert habe“. Wer sich mit
  `addListener` anmeldet (oder ein `ListenableBuilder` benutzt), wird bei `notifyListeners()` benachrichtigt und
  baut sich neu. `ToolForm`, `TabsController` und `FavoritesStore` sind `ChangeNotifier`; der Lauf liegt in `RunController`/`ToolSession` im Kern ([Kapitel 45](45-jobs.md)).
  Die Alternativen (`ValueNotifier`, `InheritedWidget`) vergleicht [Kapitel 96](96-dart-flutter-referenz.md).
- **`Future`/`async`/`await`** stehen für Arbeit, die dauert (Speicher lesen). `await` wartet auf das Ergebnis,
  ohne die Oberfläche einzufrieren. Nach jedem `await` in einem Widget muss `mounted` geprüft werden, denn das
  Widget kann inzwischen verschwunden sein.

## 2. Identität: Tool-ID, Feld-ID und die Werte-Map (U2)
Damit etwas wiederhergestellt werden kann, muss man es wiederfinden. Dafür gibt es zwei stabile Namen:

- die **Tool-ID**, zum Beispiel `rotation_rot13` oder `divide`. Sie steht in der Definition
  (`ToolDefinition.id`) und ist der Schlüssel für Tabs, Verlauf, Favoriten und Links;
- die **Feld-ID** je Eingabefeld, zum Beispiel `numerator` und `denominator` bei der Division.

Die Feld-ID steht in der `FieldSpec` ([`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/fields.dart)):

```dart
// packages/gcw_core/lib/tools/math/divide/definition.dart
const divideDefinition = ToolDefinition(
  id: 'divide',
  titleKey: 'tool.divide',
  category: 'math',
  body: FormBody([
    FieldSpec('numerator', 'divide.numerator', DecimalFieldKind()),
    FieldSpec('denominator', 'divide.denominator', DecimalFieldKind()),
  ]),
  keywords: ['divide.keywords'],
  groups: ['group.calculators'],
  order: 10,
);
```

Aus den Feld-IDs entsteht die **Werte-Map**, ein `Map<String, Object?>`. Sie ist das einzige Format, in dem
Eingaben zwischen den Bausteinen wandern: von der Oberfläche zum Kern, in den Tab-Datensatz, in den Verlauf, in
einen Link (Kapitel 35) und in den REST-Aufruf des Servers (Kapitel 65). Für die Division sieht sie so aus:

```json
{ "numerator": 1, "denominator": 0 }
```

Neben den Feld-IDs gibt es vier **reservierte Schlüssel**, die ebenfalls in der Werte-Map stehen können
(`fields.dart`): `member` (gewähltes Familienmitglied), `mode` (`encode` oder `decode` bei Codec-Tools),
`format` und `subtype` (Koordinatenformat und Untertyp). Welche davon ein Tool überhaupt annimmt, sagt der Getter
`ToolDefinition.acceptedKeys`. Alles andere lehnt der Kern mit `error_field_unknown` ab
([TOOL-041](../../spec/02-tool.md)). Feld-IDs dürfen nicht mit `_` beginnen, denn `_tab` und `_resume` sind für
Navigationszwecke reserviert ([NAV-007](../../spec/04-navigation.md)).

Warum sind die IDs ein „Vertrag“ ([STATE-001](../../spec/03-zustand.md))? Weil sie in gespeicherten Daten und
in Links stehen, die es schon gibt. Benennst du `denominator` in `divisor` um, finden alte Tabs, Verlaufseinträge
und geteilte Links das Feld nicht mehr. Eine Umbenennung braucht deshalb einen Alias und eine Migration.

```dart
// RICHTIG: Der angezeigte Text ändert sich, die ID bleibt.
FieldSpec('denominator', 'divide.denominator', DecimalFieldKind()),
// "divide.denominator" in l10n/en.arb von "Denominator" auf "Divisor" ändern.

// FALSCH: Die ID ist ein Dateiformat, keine Beschriftung.
FieldSpec('divisor', 'divide.denominator', DecimalFieldKind()),
```

Anforderung: [U2](../../anforderungen.md).

## 3. Wo die Werte leben: `ToolForm` in der App, `FieldValues` im Kern
Die Werte haben zwei Gestalten, und die Trennung ist Absicht:

1. **Roh** in der App: Die Nutzerin tippt „1,5“ in ein Textfeld. Das ist ein Text, kein Zahlenwert.
   Diese Rohwerte hält `ToolForm`.
2. **Geprüft** im Kern: Die Funktion `validateValues` ([`fields.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/fields.dart))
   prüft die Rohwerte gegen die Felddefinitionen und liefert `FieldValues` mit typisierten Gettern
   (`integer`, `decimal`, `text`, …) oder genau einen Fehler. `FieldValues` kann nur der Kern erzeugen.

```mermaid
%% caption: Der Weg eines Eingabewerts. ToolForm (App) hält Rohwerte, validateValues (Kern) macht daraus geprüfte FieldValues oder einen Fehler.
flowchart TB
  T["TextField mit TextEditingController"] --> F["ToolForm.values()"]
  F --> M["Werte-Map: Map von String auf Object"]
  M --> E["ToolEntry.runValues"]
  E --> V["validateValues"]
  V -->|"gueltig"| OK["FieldValues"]
  V -->|"ungueltig"| ER["Err mit AppException"]
  OK --> C["Tool.create und run"]
  M --> S["snapshot() fuer Tab und Verlauf"]
```

`ToolForm` ([`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_form.dart), 211 Zeilen) ist ein
`ChangeNotifier` pro Tool-Seite. Er übernimmt vier Aufgaben, die früher in jedem Tool-Widget steckten: Startwerte
setzen, Controller verwalten, Rohwerte für den Kern bauen und einen Schnappschuss für Tab und Verlauf liefern.
Die Tool-Seite selbst ([`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/tool_page.dart)) setzt nur noch
`ToolForm`, die Feld-Renderer und die `GcwRunArea` zusammen; der Lauf selbst gehört der `ToolSession` des Tabs.

Die wichtigste Methode ist `values()`:

```dart
// packages/gcw_app/lib/src/tool_form.dart
Map<String, Object?> values() {
  final accepted = definition.acceptedKeys;
  return {
    if (accepted.contains(memberKey) && member != null) memberKey: member,
    if (accepted.contains(modeKey)) modeKey: mode,
    if (accepted.contains(formatKey)) formatKey: format,
    if (accepted.contains(subtypeKey) && subtype != null) subtypeKey: subtype,
    for (final field in definition.body.fields)
      if (_raw(field) case final value?) field.id: value,
  };
}
```

Drei Eigenschaften dieser Methode sind wichtig und haben Tests in
[`tool_form_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/tool_form_test.dart):

- **Nur akzeptierte Schlüssel.** Ein ROT-13-Tool bekommt `mode`, die Division nicht. Das verhindert, dass der
  Kern wegen eines „zu viel“ gesendeten Schlüssels `error_field_unknown` meldet (Test „Codec sendet mode, andere
  Tools nicht“).
- **Ein leeres Zahlenfeld fehlt in der Map.** `ToolForm` erfindet keine `0`. Fehlt der Schlüssel, gilt entweder
  der ausdrücklich in der Definition stehende `defaultValue`, oder der Kern meldet `error_field_missing`
  (ERR-004, Test „leeres Zahlenfeld fehlt“).
- **Komma wird Punkt, Unsinn bleibt Unsinn.** `_raw` wandelt „1,5“ in `1.5` um. Aus „abc“ wird kein Fehler in der
  App, sondern der Text bleibt `abc`, und der Kern meldet `error_field_type` für genau dieses Feld. Es gibt also
  eine einzige Stelle, die Werte prüft: den Kern (Test „Komma wird Dezimalpunkt, Unsinn bleibt Text für den Kern“).

> Namensunterschied zur Spezifikation: [STATE-002](../../spec/03-zustand.md) und [STATE-003](../../spec/03-zustand.md)
> sprechen von einem `ToolModel` mit `snapshot()`, `preview`, `resultPreview` und
> `isPristine`. Der Prototyp setzt dieselbe Idee mit `ToolForm` um und hat davon `values()`, `snapshot()` und
> `hasInput`. `preview`, `resultPreview` und `isPristine` gibt es im Prototyp nicht
> (Prototyp-Abweichung).

Für die Familie (`FamilyBody`) merkt sich `ToolForm` zusätzlich das Mitglied (`member`); `null` bedeutet „zeige die
Auswahlliste“. Für Koordinatenfelder merkt es Format, Untertyp und je Teilfeld einen eigenen Controller
(`<feld>.<teil>`); beim Zusammenbauen werden die Teile mit Leerzeichen zu einem Text verbunden. Beim Laden
wird dieser Text wieder auf die Teilfelder verteilt.

## 4. Der Speicher-Port: `KeyValueStore` und sein Adapter
Gespeichert wird nicht direkt mit einem Flutter-Plugin, sondern über eine kleine Schnittstelle im Kern
([`key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/key_value_store.dart)):

```dart
// packages/gcw_core/lib/src/key_value_store.dart
abstract interface class KeyValueStore {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<List<String>?> readStringList(String key);
  Future<void> writeStringList(String key, List<String> value);
  Future<void> remove(String key);

  /// Alle Schlüssel (für Pruning/Migration).
  Future<Set<String>> keys();
}
```

Ein solches Gegenstück zu einer Steckdose nennt man **Port**. Der Kern definiert, was er braucht („lies einen
Text, schreib einen Text“). Wer dahinter steckt, entscheidet die App: Auf Android, iOS und im Web ist es
`SharedPreferences`, im Test ein Speicher im Arbeitsspeicher. Dieser Aufbau folgt der Abhängigkeitsregel
([ARCH-005](../../spec/01-architektur.md)): Der Kern kennt kein Plugin, deshalb bleibt er flutterfrei und läuft
auch im Server. `abstract interface class` bedeutet: Es gibt nur die Schnittstelle, kein Verhalten, und jede
implementierende Klasse muss alle Methoden liefern. Der Vergleich mit `abstract class` und `sealed class` steht
in [Kapitel 96](96-dart-flutter-referenz.md).

Der Adapter für die App ist eine kurze Datei und die **einzige**, die das Plugin kennt:

```dart
// packages/gcw_app/lib/src/prefs_key_value_store.dart
final class PrefsKeyValueStore implements KeyValueStore {
  PrefsKeyValueStore({
    this.prefix = '',
    Future<SharedPreferencesWithCache> Function()? open,
  }) : _open = open ?? _openDefault;

  /// z. B. `gold/`; leer für die Normal-Variante.
  final String prefix;
  final Future<SharedPreferencesWithCache> Function() _open;
  Future<SharedPreferencesWithCache>? _prefs;

  Future<SharedPreferencesWithCache> get _instance => _prefs ??= _open();

  String _key(String key) => '$prefix$key';

  @override
  Future<String?> readString(String key) async =>
      (await _instance).getString(_key(key));

  @override
  Future<void> writeString(String key, String value) async =>
      (await _instance).setString(_key(key), value);
  // … readStringList, writeStringList, remove, keys wie oben
}
```

Zwei Einzelheiten: Das Präfix trennt die Build-Varianten im Web, wo Normal, Gold und Nightly dieselbe Adresse und
damit denselben Browser-Speicher teilen ([BUILD-020](../../spec/09-build-server.md), mehr dazu in
[Kapitel 70](70-varianten.md)). Und `keys()` liefert die Schlüssel ohne Präfix zurück, damit die Stores nie
wissen müssen, in welcher Variante sie laufen.

Für Tests gibt es `InMemoryKeyValueStore` in derselben Datei: eine `Map`, die beim Ende des Tests verschwindet.
Dadurch sind Tabs, Verlauf und Favoriten ohne Plugin und ohne Gerät testbar
([`test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/support/test_services.dart)).

Die Verdrahtung passiert an genau einer Stelle, dem **Composition Root** in
[`services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/services.dart): `AppServices.standard()` baut den
`PrefsKeyValueStore` und reicht ihn an `HistoryStore`, `UsageStore` und `FavoritesStore` weiter. Widgets erzeugen
nie selbst einen Store.

```dart
// packages/gcw_app/lib/src/services.dart
factory AppServices.standard() {
  final storage = PrefsKeyValueStore(prefix: storagePrefix);
  return AppServices(
    history: HistoryStore(storage),
    usage: UsageStore(storage),
    storage: storage,
    assets: const RootBundleAssetSource(),
    now: DateTime.now,
    newId: () => DateTime.now().microsecondsSinceEpoch.toString(),
    tools: core.toolDefinitions,
    loadTool: core.loadTool,
  );
}
```

`now` (Uhr) und `newId` (ID-Erzeuger) sind ebenfalls Teil der Dienste. Im Test werden sie durch eine feste Uhr und
fortlaufende IDs (`id-1`, `id-2`, …) ersetzt. Dadurch sind Tests wiederholbar, ohne `DateTime.now()` zu
mocken.

## 5. Schlüssel und Datensätze: `v1/<bereich>/…` und `{v, data}`
### 5.1 Das Schlüsselschema
Jeder Datensatz liegt unter genau einem Schlüssel. Das Schema ist
`v1/<bereich>/<id>` ([STATE-008](../../spec/03-zustand.md)): `v1` ist die Versionsnummer des Schemas, der Bereich
sagt, wozu der Datensatz gehört (`settings`, `tabs`, `favorites`, …), die ID macht ihn eindeutig. Im Prototyp
kommen diese Schlüssel vor:

| Schlüssel | Inhalt | Format | Geschrieben von |
|---|---|---|---|
| `v1/tabs/<tabId>` | Tool-ID und Werte eines Tabs | Datensatz `{v, data}` | `TabsController._persistTab` |
| `v1/tabs/index` | Reihenfolge der Tab-IDs | Liste von Texten | `TabsController._persistTabs` |
| `v1/tabs/active` | ID des aktiven Tabs, leer wenn keiner | Text | `TabsController._persistTabs` |
| `v1/tabs/preview` | die Vorschau (Tool ohne Tab) | Datensatz `{v, data}` | `TabsController._persistPreview` |
| `v1/favorites` | geordnete Tool-IDs | Liste von Texten | `FavoritesStore.toggle` |
| `v1/settings/locale`, `…/theme`, `…/font.level`, `…/coord.default` | Einstellungen | Text | `PrototypeApp`, `TabHost` |

Die Spezifikation nennt außerdem die Bereiche `tool_state`, `history`, `recents`, `tool_data`, `usage` und `meta`.
Familien nutzen `v1/<bereich>/<familie>/<member>`, damit die alten Einzelseiten migrierbar bleiben
([STATE-031](../../spec/03-zustand.md)).

> `HistoryStore` und `UsageStore` folgen [STATE-038](../../spec/03-zustand.md): Schlüssel `v1/history/index`,
> `v1/history/<id>` und `v1/usage/<toolId>`, jeder Datensatz mit Umschlag `{v, data}`
> ([STATE-006](../../spec/03-zustand.md), [STATE-008](../../spec/03-zustand.md)). Eine Abweichung bleibt:
> [ADR-0004](../../adr/ADR-0004-identitaet-zustand-persistenz.md) nennt
> `v1/tabs/session` als einen Schlüssel für die Tab-Liste, der Prototyp schreibt je Tab einen eigenen Schlüssel
> (`v1/tabs/<tabId>`), was dem Grundsatz „ein Datensatz, ein Schlüssel“ besser entspricht.

> **Änderung (Review R6):** Der Tab-Record ist jetzt `v:2` mit einer Liste `frames` (Tool zu Tool legt einen Stapel an, [Kapitel 35](35-navigation.md)). `v:1`-Sätze bleiben lesbar. Die vollständige Erklärung der Persistenz (Schlüsseltabelle, Plattformen, Migration, Aufräumen) steht in [Abschnitt 15](#15-persistenz-im-detail-review-r6).

### 5.2 Das Datensatzformat `{v, data}`
Jeder Datensatz ist ein kleines JSON-Objekt mit zwei Feldern: `v` ist die Version des Formats, `data` der
eigentliche Inhalt ([STATE-006](../../spec/03-zustand.md)). So schreibt der Prototyp einen Tab:

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
/// Schreibt immer `v:2` (nur IDs und Werte, keine Bytes; STATE-043).
static String _encode(TabSnapshot tab) => jsonEncode({
  'v': 2,
  'data': {
    'frames': [
      for (final frame in tab.frames)
        {'toolId': frame.entry.id, 'values': frame.values},
    ],
    'resultPreview': ?tab.resultPreview,
  },
});

void _persistTab(TabSnapshot tab) {
  services.storage.writeString('v1/tabs/${tab.id}', _encode(tab));
}
```

Der gespeicherte Text sieht für einen ROT-13-Tab so aus (die Tab-ID steckt im Schlüssel, nicht im Inhalt):

```json
{
  "v": 2,
  "data": {
    "frames": [
      { "toolId": "rotation_rot13", "values": { "input": "Hello", "mode": "encode" } }
    ]
  }
}
```

Wozu ist `v` gut? Irgendwann ändert sich das Format von `data`, zum Beispiel weil ein Feld einen neuen Namen
bekommt. Mit der Versionsnummer kann der Lesecode erkennen, welche Fassung er vor sich hat, und alte Datensätze
einzeln umbauen, statt alles auf einmal zu migrieren. Die Spezifikation verlangt, dass eine **unbekannte**
Version in den Safe-Mode führt, in dem nichts geschrieben wird ([STATE-011](../../spec/03-zustand.md),
[STATE-019](../../spec/03-zustand.md)). Der Prototyp liest tolerant: `_readRecord` versteht `v:2` und das alte `v:1` (ein Frame) und ignoriert einen Datensatz
mit unbekannter Version oder kaputtem `data`. Ein Safe-Mode ist im Prototyp nicht gebaut.

### 5.3 Warum kein großes JSON
Die naheliegende Alternative wäre eine einzige Datei oder ein einziger Schlüssel `appstate` mit allem darin. Das
wirkt einfach, ist aber aus drei Gründen schlecht ([STATE-007](../../spec/03-zustand.md)):

1. **Jede kleine Änderung schreibt alles neu.** Tippt die Nutzerin einen Buchstaben, müsste die App zehn Tabs,
   den Verlauf und die Favoriten noch einmal serialisieren und speichern. Mit einem Datensatz je Tab schreibt
   `snapshotTab` nur den einen Tab (Test „Snapshot schreibt nur den geänderten Tab“).
2. **Ein Fehler zerstört alles.** Ist ein einzelner Datensatz beschädigt, wird nur dieser ignoriert. In einem
   Sammel-JSON wäre alles unlesbar.
3. **Der Speicher kann voll sein.** Im Web liegt alles in `localStorage`. [ADR-0004](../../adr/ADR-0004-identitaet-zustand-persistenz.md)
   hält Messwerte aus Chrome fest: 20 Tabs mit je 12 KiB schreiben in 1,4 ms, 1.000 Verlaufsschlüssel in 10,7 ms,
   die Quote des Browsers liegt bei etwa 4,7 MB (Spike S-7). Das ist keine Grenze der App: Wir setzen keine festen Limits.
   Schlägt das Schreiben fehl (Quote, Speicher voll), meldet der Speicher einen **typisierten Fehler**, der nie
   verschluckt wird.

   > **Änderung (Review R6):** Die frühere Größenbegrenzung für Tabs und Verlauf entfällt; Tabs haben keine Obergrenze. Verlauf und App-Zwischenablage räumen sich stattdessen nach zwei Einstellungen auf: `keepDays` (älter als X Tage) und `keepEntries` (jenseits der neuesten Y), `0` = aus; Standard (Annahme) Verlauf 30 Tage / 0, Zwischenablage 7 Tage / 0. Das läuft beim App-Start und nach einer Änderung der Einstellung, über die reine Funktion `retention.dart` im Kern mit injizierbarer Uhr ([STATE-041, STATE-042](../../spec/03-zustand.md); [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

## 6. Persistenz neu bewertet: Was gibt es als Bordmittel? (U4)
> **Änderung (Review R6):** Die Entscheidung ist gefallen: einheitlich `shared_preferences` mit `SharedPreferencesWithCache` ([ADR-0050](../../adr/ADR-0050-persistenz-einheitlich-shared-preferences.md), [STATE-045](../../spec/03-zustand.md)). Die Erklärung steht in [Abschnitt 15](#15-persistenz-im-detail-review-r6).

Die Anforderung [U4](../../anforderungen.md) fragt: „Gibt es bessere Bordmittel als einen String in
SharedPreferences?“ Die Antwort in [ADR-0004](../../adr/ADR-0004-identitaet-zustand-persistenz.md) vergleicht drei
Wege:

| Weg | Urteil | Begründung |
|---|---|---|
| Strings in `SharedPreferences`, strukturlos (Altbestand) | verworfen | kein Format, keine Version, 42 Schlüssel und 303 Zugriffsstellen im Bestand ([`bestand.md`](../../bestand.md)) |
| **typisierte Datensätze hinter `KeyValueStore`** (gewählt) | angenommen | ein Bordmittel, funktioniert auf Android, iOS und Web, Format versioniert, Adapter austauschbar |
| SQLite (Drift, sqflite) | vertagt | mehr Mächtigkeit als nötig, im Web ein Sonderweg, zusätzliche Abhängigkeit |

Der Gewinn gegenüber dem Altbestand liegt also nicht in einer neuen Speichertechnik, sondern in **Struktur**:
einheitliche Schlüssel, ein Datensatz je Sache, eine Versionsnummer, eine Schnittstelle. Weil der Adapter hinter dem
Port steht, kann ein späterer Wechsel (zum Beispiel auf SQLite für sehr große Verläufe) ohne Änderung an Stores und
Widgets erfolgen. Das ist die Idee hinter Szenario 14 der Abnahme: Es ändert sich nur die Wrapper-Datei. Wann man
neu entscheiden sollte, steht im ADR: wenn Datensätze regelmäßig sehr groß werden, wenn der Web-Speicher an
seine Quote stößt oder wenn Schreiblast auf langsamen Geräten sichtbar wird.

> Hinweis zum Adapter: Das ADR nennt als Zielbild `SharedPreferencesWithCache`. Der Prototyp verwendet noch
> `SharedPreferences.getInstance()` (siehe `prefs_key_value_store.dart`). Beide Varianten stehen hinter
> derselben Schnittstelle. Die Wahl ändert nur diese eine Datei.

## 7. Tabs
### 7.1 Vorschau und Tab: zwei Dinge, die man auseinanderhalten muss
Tippt die Nutzerin in der Toolliste auf ein Tool, öffnet sich das Tool, aber es entsteht **kein Tab**
([STATE-013](../../spec/03-zustand.md)). Das Tool ist eine **Vorschau**: Sie lebt, solange man darin arbeitet,
und wird verworfen, sobald man zurückgeht oder ein anderes Tool öffnet. Erst ein ausdrücklicher Wunsch erzeugt einen
**Tab**: das Kopiersymbol „In neuen Tab kopieren“ in der Kopfzeile des Tools. Das Handy-Verhalten sieht so aus:

!shots[proto](proto-tabs-compact "Ein geöffneter Tab auf dem Handy mit Zurück-Pfeil, Stern und Schließen-Knopf"; proto-tabs-sheet "Das Tabs-Sheet mit zwei Tabs und je einem Schließen-Knopf")

Warum diese Trennung? Wer nur kurz ein Tool ausprobiert, soll nicht nach einer Stunde 40 offene Tabs haben. Wer
dagegen ein Rätsel in zwei Tools parallel löst, kopiert bewusst. Zwei Tabs desselben Tools sind unabhängig
voneinander; beim Kopieren werden die Werte einmal übernommen und danach nicht mehr abgeglichen
([STATE-014](../../spec/03-zustand.md), [NAV-009](../../spec/04-navigation.md)).

Die UI-Spezifikation legt fest, was die Nutzerin davon sieht: eine feste Zielliste mit „Tabs“ als eigenem Ziel,
einen Zähler dort und die Tabs-Seite (siehe [05-app-rahmen.md](../../../ui/doc/spec/05-app-rahmen.md) und
[06-zustand.md](../../../ui/doc/spec/06-zustand.md), Abschnitt 9). So sieht das Zielbild auf dem Handy aus:

!shot[ui](tabs-handy "Zielbild der UI-Spezifikation: Tabs auf dem Handy")

### 7.2 Der Lebenszyklus eines Tabs
```mermaid
%% caption: Lebenszyklus von Vorschau und Tab im TabsController. Methodennamen stehen an den Übergängen.
stateDiagram-v2
  [*] --> Vorschau : open
  Vorschau --> Vorschau : open anderes Tool
  Vorschau --> Verworfen : leaveTool oder closeCurrent
  Vorschau --> TabAktiv : duplicate legt einen neuen Tab an
  TabAktiv --> TabImHintergrund : select anderer Tab
  TabImHintergrund --> TabAktiv : select
  TabAktiv --> Geschlossen : closeTab oder closeCurrent
  TabImHintergrund --> Geschlossen : closeTab
  TabAktiv --> Ohne : leaveTool
  Ohne --> TabAktiv : select
  Verworfen --> [*]
  Geschlossen --> [*]
```

Lies das Diagramm so: Eine Vorschau entsteht durch `open`. Sie endet entweder durch „Zurück“ (`leaveTool`), durch
das Schließen-Symbol (`closeCurrent`) oder durch das Öffnen eines anderen Tools. Aus einer Vorschau wird nie
selbst ein Tab. `duplicate` legt stattdessen einen **neuen** Tab mit denselben Werten an: aus der Vorschau am Ende
der Liste (und angezeigt), aus einem Tab direkt hinter dem Original (die Seite bleibt stehen,
[STATE-037](../../spec/03-zustand.md)). Ein Tab bleibt gespeichert,
auch wenn man mit `leaveTool` zum Ziel zurückgeht (Zustand „Ohne“: kein Tool wird gezeigt, der Tab ist aber noch
da). Nur `closeTab` oder `closeCurrent` löschen ihn samt Datensatz.

### 7.3 Der `TabsController`
Der Rahmen `TabHost` ([`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/tab_host.dart)) ist nur Darstellung.
Alles, was zu Tabs gehört, liegt in `TabsController` ([STATE-032](../../spec/03-zustand.md), 250 Zeilen). Das hat
zwei Vorteile: Die Logik ist ohne Widgets testbar (`tabs_controller_test.dart` hat neun Tests), und mehrere
Teile der Oberfläche (untere Leiste, Seitenleiste, Tabs-Sheet) lesen dieselbe Quelle. Der Zähler am Ziel „Tabs“
kommt immer aus `TabsController.count`.

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
class TabsController extends ChangeNotifier {
  TabsController(this.services);

  final AppServices services;
  final List<TabSnapshot> tabs = [];
  TabSnapshot? preview;
  int index = 0;
  // …
}
```

`index` ist die Stelle im `IndexedStack` des Rahmens: `0` ist die Vorschau oder die Zielseite, `1` bis `n` sind die
Tabs. Ein `IndexedStack` zeigt genau ein Kind, **hält aber alle Kinder am Leben**. Darum behält jeder Tab seine
Eingaben, wenn die Nutzerin zwischen Tabs wechselt: Das Widget des anderen Tabs wird nicht zerstört, sondern nur
nicht gezeigt.

```dart
// packages/gcw_app/lib/tab_host.dart
final pages = IndexedStack(
  index: _tabs.index,
  children: [
    if (_tabs.preview case final preview?)
      _toolPage(preview, preview: true)
    else
      _destinationPage(),
    for (final tab in _tabs.tabs) _toolPage(tab, preview: false),
  ],
);
```

Die Spezifikation nennt für einen Tab zusätzliche Eigenschaften (`pristine`, `preview`,
`resultPreview`, `touchedAt`, [STATE-012](../../spec/03-zustand.md)); eine Obergrenze für die Zahl der Tabs gibt es nicht ([STATE-016](../../spec/03-zustand.md): ENTFALLEN). Der Prototyp hält je Tab nur `id`, `entry` und `values`
(`TabSnapshot`). Die Liste ist nicht begrenzt (die frühere Snackbar `tabs_full` und der Schnitt mit `take(maxTabs)` entfallen).

### 7.4 Tab-ID statt Listenposition (STATE-033)
Jeder Tab hat eine **ID**, die der Controller beim Anlegen über `services.newId()` vergibt. Alle Operationen, die
einen bestimmten Tab betreffen, nehmen diese ID: `closeTab(String id)`, `snapshotTab(String id, values)`.
Warum nicht einfach die Position in der Liste? Ein Beispiel zeigt das Problem. Es gibt drei Tabs A, B, C. Die
Seite von Tab C hat sich gemerkt „ich bin Position 3“. Jetzt wird Tab A geschlossen. B und C rücken nach, C steht
auf Position 2. Wenn die Seite von C jetzt beim Entladen ihren Stand an „Position 3“ meldet, überschreibt sie
einen Tab, den es nicht mehr gibt, oder schlimmer: den falschen.

```dart
// FALSCH (so gibt es das im Prototyp nicht): Die Position kann sich ändern, während der Rückruf noch wartet.
onSnapshot: (values) => _tabs.snapshotAt(position, values),

// RICHTIG: Die ID ändert sich nie. Eine unbekannte ID bleibt wirkungslos.
onSnapshot: (values) => _tabs.snapshotTab(tab.id, values),
```

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
void snapshotTab(String id, Map<String, Object?> values) {
  final tab = tabs.where((candidate) => candidate.id == id).firstOrNull;
  if (tab == null) return;
  tab.values
    ..clear()
    ..addAll(values);
  _persistTab(tab);
}
```

Dasselbe gilt für die Widgets. Der Rahmen gibt jeder Tool-Seite einen `ValueKey('tab-<id>')`. Ein **Key** sagt
Flutter, welches Widget zu welchem Objekt gehört. Ohne Key ordnet Flutter nach Position zu: Nach dem Schließen
eines Tabs bekäme der Nachbar den Zustand des geschlossenen. Die Regel steht in
[STATE-033](../../spec/03-zustand.md); den Fall schützt der Test
[`tabs_close_regression_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/tabs_close_regression_test.dart):
Er legt zwei Tabs mit „AAA“ und „BBB“ an, schließt den ersten und prüft, dass der übrig gebliebene Datensatz
„BBB“ enthält. Das Entladen der geschlossenen Seite ruft intern noch `snapshotTab` mit der alten ID auf. Weil
diese ID nicht mehr existiert, passiert nichts.

### 7.5 Eingabe speichern: entprellt, nicht bei jedem Tastendruck
Der Rahmen gibt jeder `ToolPage` einen Rückruf `onSnapshot` mit. Die Seite meldet damit den aktuellen Stand, aber
nicht nach jedem Buchstaben: Sie wartet 400 Millisekunden Ruhe ab. Dieses Verfahren heißt **Entprellen** (englisch
*debounce*). Ohne Entprellen würde ein schneller Tipper Dutzende Schreibvorgänge pro Sekunde auslösen.

```dart
// packages/gcw_app/lib/src/tool_page.dart
void _onFormChanged() {
  _rebuild();
  _savedOnLeave = false;
  _snapshotTimer?.cancel();
  _snapshotTimer = Timer(const Duration(milliseconds: 400), () {
    if (mounted) widget.onSnapshot?.call(_form.snapshot());
  });
}
```

Jede Änderung stoppt den laufenden `Timer` und startet einen neuen. Der Rückruf läuft erst, wenn 400 ms lang
nichts mehr geändert wurde. Der Rahmen entscheidet, wohin der Stand geht: in die Vorschau
(`snapshotPreview`) oder in den Tab mit der ID (`snapshotTab`).

```mermaid
%% caption: Eingabe speichern. Der Stand wird erst nach 400 ms Ruhe geschrieben und landet im Datensatz des Tabs mit dieser ID.
sequenceDiagram
  participant N as Nutzerin
  participant F as ToolForm
  participant P as ToolPage
  participant C as TabsController
  participant S as KeyValueStore
  N->>F: tippt in ein Textfeld
  F->>P: notifyListeners
  P->>P: Timer 400 ms neu starten
  N->>F: tippt weiter
  F->>P: notifyListeners
  P->>P: Timer 400 ms neu starten
  Note over P: 400 ms Ruhe
  P->>F: snapshot
  F-->>P: Werte-Map
  P->>C: snapshotTab mit Tab-ID und Werten
  C->>S: writeString v1/tabs/ID als Datensatz v und data
```

Der Test „Snapshot schreibt nur den geänderten Tab“ und der App-Test „Tab überlebt einen Neustart“ (der nach dem
Tippen ausdrücklich 500 ms wartet, „entprellter Snapshot“) belegen diesen Ablauf.

Die Spezifikation verlangt außerdem, dass der Host beim Wechsel in `paused`, `hidden` oder `detached` offene
Änderungen sofort schreibt ([STATE-022](../../spec/03-zustand.md)). Der Prototyp tut das in
`didChangeAppLifecycleState` der Tool-Seite für `paused` und `hidden`: Der Entprell-Timer wird abgebrochen und der
Tab-Stand sofort gemeldet. Einen **Verlaufseintrag** schreibt die Pause bewusst nicht
([STATE-038](../../spec/03-zustand.md), ui:ST-68). Hintergrund: Auf dem Handy darf das System
eine App im Hintergrund jederzeit beenden. Alles, was bis dahin nur im Timer wartete, wäre verloren.

### 7.6 Neustart: wie der Zustand zurückkommt
Beim Start lädt der Rahmen die Tabs. Das ist ein Lesevorgang, der Kaputtes einfach überspringt:

```dart
// packages/gcw_app/lib/src/tabs_controller.dart
Future<void> load() async {
  final storage = services.storage;
  final ids = await storage.readStringList('v1/tabs/index') ?? const [];
  final loaded = <TabSnapshot>[];
  for (final id in ids) {
    final record = _readRecord(await services.storage.readString('v1/tabs/$id'));
    if (record == null) continue;
    try {
      final frames = <TabFrame>[];
      for (final (toolId, values) in record.frames) {
        frames.add(TabFrame('f${frames.length}', await services.loadTool(toolId), values));
      }
      loaded.add(TabSnapshot.frames(id, frames,
          resultPreview: record.resultPreview, assets: _newStore(id)));
    } on UnknownToolException {
      continue;
    }
  }
  for (final old in tabs) {
    _disposeSessions(old);
  }
  tabs..clear()..addAll(loaded);
  // ui:ST-113: Tabs sind da, aber keiner wird angezeigt (Startseite).
  if (preview == null) index = 0;
  notifyListeners();
}
```

Der Weg im Einzelnen: `v1/tabs/index` nennt die Tab-IDs in ihrer Reihenfolge. Zu jeder ID wird der Datensatz
gelesen. Fehlt er oder ist er kaputt, wird der Tab übersprungen. Dann lädt `services.loadTool` das Tool-Modul zur
gespeicherten Tool-ID (im Web ist das ein eigener Download, siehe Kapitel 35). Gibt es das Tool nicht mehr,
etwa weil es entfernt wurde, wirft `loadTool` eine `UnknownToolException`; sie wird gefangen und der Tab
übersprungen ([TOOL-042](../../spec/02-tool.md)). Ein anderer Fehlertyp (`StateError`) wäre falsch, weil `Error`
in Dart einen Programmierfehler meldet, keinen erwarteten Zustand.

```mermaid
%% caption: App-Neustart. Der TabsController liest Index und Datensätze, lädt die Tool-Module und baut die Seiten mit den gespeicherten Werten.
sequenceDiagram
  participant A as PrototypeApp
  participant H as TabHost
  participant C as TabsController
  participant S as KeyValueStore
  participant L as loadTool
  participant P as ToolPage
  A->>S: liest v1/settings Sprache Theme Schrift
  A->>H: home TabHost
  H->>C: load
  C->>S: readStringList v1/tabs/index
  loop je Tab-ID
    C->>S: readString v1/tabs/ID
    C->>L: loadTool mit toolId
    L-->>C: ToolEntry
  end
  C->>S: readString v1/tabs/active
  C-->>H: notifyListeners
  H->>P: ToolPage mit initialValues
  P->>P: ToolForm setzt Startwerte
```

Nach dem Neustart steht die App auf der **Startseite**: Die Tabs sind geladen, aber keiner wird angezeigt, und eine
Vorschau wird verworfen ([STATE-036](../../spec/03-zustand.md), ui:ST-113). Die Tests „Neustart: Tabs da, keiner
angezeigt“ und „Neustart verwirft die Vorschau“ in
[`tabs_controller_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/tabs_controller_test.dart) bauen dazu einen
zweiten `TabsController` auf demselben Speicher. Das ist das Szenario 7 der Abnahme: dasselbe Tool in zwei Tabs,
Werte kopieren, App neu starten, Zustand ist da.

Zwei Punkte aus der Spezifikation sind im Prototyp **nicht** gebaut: der Parameter `_tab` in der URL, der den
aktiven Tab nennt ([NAV-008](../../spec/04-navigation.md)), und die Regel, dass ein Tab-Wechsel das Job-Abonnement
kündigt ([NAV-011](../../spec/04-navigation.md)). Der Prototyp kündigt das Abo erst beim Entladen der Seite
(Kapitel 45). Weil der `IndexedStack` alle Seiten am Leben hält, folgt aus dem Code, dass ein Job in einem
Hintergrund-Tab weiterläuft, bis der Tab geschlossen wird (nicht getestet). Das wäre eine Abweichung von
[JOB-015](../../spec/15-jobs.md).

## 8. Verlauf: beim Verlassen, nicht bei jeder Eingabe
Der Verlauf ist die Liste „zuletzt benutzter Stände“. Er soll nicht jede Zwischeneingabe festhalten, sonst enthielte
er fünf Einträge für „H“, „He“, „Hel“, „Hell“, „Hello“. Darum gilt [STATE-015](../../spec/03-zustand.md): Ein
Eintrag entsteht **beim Verlassen** des Tools oder beim Schließen, nicht bei jeder Eingabe.

Der Prototyp setzt das in `_saveOnLeave` der Tool-Seite um. Die Methode läuft beim Entladen der Seite (`dispose`),
**nicht** beim Wechsel der App in den Hintergrund (dort wird nur der Tab-Stand gesichert, Abschnitt 7.5):

```dart
// packages/gcw_app/lib/src/tool_page.dart
Future<void> _saveOnLeave() async {
  if (_savedOnLeave) return;
  _savedOnLeave = true;
  // Tab-Stand immer melden, damit ein Neustart ihn hat.
  widget.onSnapshot?.call(_form.snapshot());

  final state = _session.controller.state;
  final output = state.output;
  final error = state.error;
  if (!_form.hasInput && output == null && error == null) return;
  final onSaved = widget.onSaved;
  if (onSaved == null) return;

  final text = output == null
      ? (error?.code ?? '-')
      : formatToolOutput(output);
  await onSaved(
    HistoryEntry(
      id: widget.services.newId(),
      toolId: widget.entry.id,
      at: widget.services.now(),
      summary: text.length > 80 ? '${text.substring(0, 80)}…' : text,
      values: _form.snapshot(),
    ),
  );
}
```

Die Zeilen lesen sich so: Zuerst wird der Tab-Stand gemeldet. Dann wird geprüft, ob es überhaupt etwas zu
speichern gibt (leere Seite ohne Ergebnis erzeugt keinen Eintrag). Der Flag `_savedOnLeave` verhindert doppeltes
Speichern, wenn die Seite mehrfach verlassen wird; jede neue Eingabe setzt ihn zurück
(`_onFormChanged`). Die Zusammenfassung (`summary`) ist das Ergebnis, auf 80 Zeichen gekürzt, oder bei einem Fehler
der Fehlercode.

`HistoryStore` ([`history.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/history.dart)) schreibt einen Datensatz je
Eintrag (`v1/history/<id>`, Umschlag `{v, data}`) und einen Index `v1/history/index` für die Reihenfolge. Er behält
alle Einträge ohne Obergrenze ([STATE-038](../../spec/03-zustand.md)):

```dart
// packages/gcw_app/lib/src/history.dart (Ausschnitt aus HistoryStore.add)
final record = jsonEncode({'v': 1, 'data': entry.toJson()});
await _store.writeString(_recordKey(entry.id), record);
final previous = await _store.readStringList(_indexKey) ?? const [];
final ids = [entry.id, ...previous.where((id) => id != entry.id)];
// Index mit ids schreiben, nichts wird abgeschnitten
```

Der neue Eintrag steht vorn. Beim Lesen (`load`) überspringt der Store Datensätze, die sich nicht als JSON lesen
lassen oder keinen gültigen Umschlag haben. Auch `HistoryEntry.fromJson` liefert bei unvollständigen Daten `null`
statt erfundener Werte ([ERR-004](../../spec/06-fehler.md)). Der Test
[`history_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/test/history_test.dart) prüft die Reihenfolge
(neueste zuerst), die Schlüssel mit Umschlag und den übersprungenen kaputten Datensatz.

Der Rahmen erhöht beim Speichern auch den **Nutzungszähler** (`UsageStore.increment`), aus dem die Sortierung
„Häufig“ auf der Startseite entsteht ([STATE-023](../../spec/03-zustand.md)). Der Zähler ist vom Verlauf
unabhängig: Wer den Verlauf löscht, behält die Zähler (und kann sie in den Einstellungen getrennt zurücksetzen).

Ein Tipp auf einen Verlaufseintrag öffnet das Tool mit den alten Werten: `HistoryPage` gibt den Eintrag an den
Rahmen zurück, der `openById(toolId, initial: values)` aufruft. Die Werte-Map kommt also dort wieder an, wo sie
herkam.

!shot[proto](proto-history "Die Verlaufsseite im Prototyp mit einem gespeicherten ROT-13-Stand und dem Symbol zum Wiederöffnen")

Das Zielbild aus der UI-Spezifikation zeigt den Verlauf als Sheet im Tool:

!shot[ui](sheet-verlauf-handy "Zielbild: der Verlauf als Sheet auf dem Handy")

Es gibt keine feste Obergrenze für Einträge oder Größe ([STATE-010](../../spec/03-zustand.md): ENTFALLEN); aufgeräumt wird nach `keepDays`/`keepEntries` ([STATE-041](../../spec/03-zustand.md)). Ein Eintrag ohne verbleibende Nutzdaten wird verworfen
([STATE-025](../../spec/03-zustand.md)).

## 9. Favoriten und Nutzungszähler
Favoriten sind eine **Menge von Tool-IDs** ohne eigene Reihenfolge unter `v1/favorites`; angezeigt wird alphabetisch
nach Titel ([STATE-034](../../spec/03-zustand.md), [ST-121](../../../ui/doc/spec/06-zustand.md)). Der Speicher
schreibt die IDs als Stringliste. Der Stern in der Tool-Kopfzeile, die Favoritenseite und die Seitenleiste
lesen dieselbe Quelle, `FavoritesStore`:

```dart
// packages/gcw_app/lib/src/favorites.dart
final class FavoritesStore extends ChangeNotifier {
  FavoritesStore(this._store);

  final KeyValueStore _store;
  static const _key = 'v1/favorites';
  List<String> _ids = const [];

  List<String> get ids => _ids;
  bool contains(String id) => _ids.contains(id);

  Future<void> load() async {
    _ids = await _store.readStringList(_key) ?? const [];
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    _ids = contains(id) ? [..._ids.where((x) => x != id)] : [..._ids, id];
    notifyListeners();
    await _store.writeStringList(_key, _ids);
  }
}
```

Beachte die Reihenfolge in `toggle`: Erst wird `_ids` neu gesetzt und `notifyListeners()` gerufen (die Oberfläche
reagiert sofort), danach wird gespeichert. Der Stern wartet also nicht auf den Speicher. Weil es **eine** Quelle gibt,
können sich Stern und Liste nicht widersprechen; der App-Test „Favorit setzen erscheint unter Favoriten“ prüft das.
Weil `FavoritesStore` ein `ChangeNotifier` ist, bauen sich die Teile neu, die ihn per `ListenableBuilder` oder
`addListener` beobachten (im Rahmen: `_services.favorites.addListener(_rebuild)`).

Unbekannte IDs in der Liste (ein entferntes Tool) werden bei der Anzeige übersprungen, aber nicht gelöscht
([STATE-034](../../spec/03-zustand.md)). So kommt ein Favorit zurück, wenn das Tool nach einem Downgrade wieder
da ist.

!shots[proto](proto-favorites "Favoritenseite im Prototyp"; proto-nav-tools "Tools-Seite mit Gruppen, aus der man Favoriten setzt")

> Früher widersprachen sich Architektur und UI-Spezifikation (geordnete Liste gegen Menge). Das ist entschieden:
> [STATE-034](../../spec/03-zustand.md) folgt jetzt [ST-121](../../../ui/doc/spec/06-zustand.md), eine Menge ohne
> `reorder`. `FavoritesPage` sortiert die Anzeige alphabetisch nach Titel.

## 10. Das Standard-Koordinatenformat (STATE-035)
Ein Koordinaten-Tool kennt mehrere Formate (DMM, Gauß-Krüger, …). Welches beim ersten Öffnen vorgewählt ist, legt
die Nutzerin in den Einstellungen fest. Der Wert steht unter `v1/settings/coord.default`; der Rahmen liest ihn
beim Start und gibt ihn jeder `ToolPage` als `defaultCoordinateFormat` mit. Die Regel
([STATE-035](../../spec/03-zustand.md)): Das Standardformat gilt nur, wenn **kein** gespeichertes `format`
vorhanden ist. Ein gespeicherter Wert hat Vorrang. Genau das steht im Konstruktor von `ToolForm`:

```dart
// packages/gcw_app/lib/src/tool_form.dart
format =
    initial[formatKey] as String? ??
    defaultCoordinateFormat ??
    coordinateFormats.first.key;
```

Die drei Fälle der Kette: gespeichert (Tab, Verlauf, Link) vor Standard aus den Einstellungen vor erstem Format der
Liste. Der Rahmen übernimmt einen gespeicherten Standard nur, wenn `coordinateFormatByKey(stored)` das Format
noch kennt; ein entferntes Format fällt auf den ersten Eintrag zurück. Getestet in `tool_form_test.dart` und im
App-Test „Standard-Koordinatenformat gilt beim Öffnen“.

!shot[proto](proto-coord-dmm "Koordinaten-Tool mit vorbefüllten DMM-Teilfeldern, das Standardformat stammt aus den Einstellungen")

## 11. Geheime Werte: entfallen (Ausblick)

Alle Eingaben in GC Wizard sind öffentlich; es gibt keinen Speicher für vertrauliche Werte und kein `sensitive`-Kennzeichen für Vertraulichkeit. Spätere Idee: Nutzer-API-Schlüssel, nicht Teil des Umfangs; dann `SecretStore` hinter einer Schnittstelle. Der Mapbox-Token ist ein öffentlicher Client-Token, der über die Build-Konfiguration (`dart-define`) einkompiliert wird, nicht exportiert und nicht in den Einstellungen liegt: Es darf nur ein öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) nie ([Kapitel 70](70-varianten.md)).

> **Änderung (Review R6):** Der bisherige Abschnitt zu `SecretStore`, Demo-Token und Keystore/Keychain entfällt, weil es keine vertraulichen Nutzerdaten gibt ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)).

## 12. So setzt du es um
Die gute Nachricht: Für ein neues Tool musst du **nichts** zu Zustand schreiben. Die folgenden Punkte zeigen, was
du entscheidest und was du testest.

**Neues Eingabefeld, das automatisch gespeichert wird.**

1. Füge in der `definition.dart` deines Tool-Ordners eine `FieldSpec` mit stabiler ID hinzu (Abschnitt 2).
2. Wähle die passende `FieldKind`; sie entscheidet, wie `ToolForm` den Wert hält und prüft.
3. Das war alles. Tab, Verlauf, Neustart und Link nutzen die Werte-Map.

**Ein neuer Store für eine App-Funktion** (zum Beispiel „zuletzt benutzte Suchbegriffe“).

1. Lege eine Datei in `gcw_app/lib/src/` an, die `KeyValueStore` im Konstruktor nimmt (wie `FavoritesStore`).
2. Wähle einen Schlüssel nach dem Schema `v1/<bereich>/<id>` und schreibe den Inhalt als `{v, data}`.
3. Trage den Store in `AppServices` ein (Composition Root, `services.dart`), nicht in einem Widget.
4. Teste ihn mit `InMemoryKeyValueStore`, ohne Plugin.

```dart
// Test-Skizze nach dem Vorbild von history_test.dart
final store = FavoritesStore(InMemoryKeyValueStore());
await store.toggle('divide');
expect(store.ids, ['divide']);
```

**Tab-Operationen im Controller.** Neue Operationen nehmen **immer** die Tab-ID. Schreibe den Test so, dass er
einen Tab schließt, bevor ein Rückruf mit dessen ID ankommt (Vorbild: `tabs_close_regression_test.dart`).

## 13. Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| Ein Tool hält Eingaben im `State` statt in der Definition und im `ToolForm` | Beim Wechsel oder Neustart sind sie weg ([STATE-002](../../spec/03-zustand.md)) | Felder in der `FieldSpec` beschreiben |
| Feld-ID zugleich als Beschriftung benutzt und später geändert | alte Tabs, Verlauf und Links finden das Feld nicht | ID stabil lassen, Text im ARB ändern |
| Tab über Listenposition adressiert | falscher Tab wird überschrieben ([STATE-033](../../spec/03-zustand.md)) | Tab-ID verwenden |
| Bei jedem Tastendruck speichern | Schreiblast, Ruckeln | entprellt über `onSnapshot` |
| Verlaufseintrag bei jeder Eingabe | Verlauf voller Zwischenstände ([STATE-015](../../spec/03-zustand.md)) | beim Verlassen speichern |
| Ein Plugin direkt im Store verwenden | nicht testbar, Kern nicht flutterfrei | `KeyValueStore` im Konstruktor |
| `Map` aller Tool-Zustände in einem Schlüssel | Sammel-JSON ([STATE-007](../../spec/03-zustand.md)) | ein Datensatz je Sache |
| `0` einsetzen, wenn ein Zahlenfeld leer ist | stiller Default (ERR-004) | Schlüssel weglassen, der Kern meldet `error_field_missing` |

## 14. Wo steht was
| Thema | Spezifikation | Prototyp | Test |
|---|---|---|---|
| Identität, Werte-Map | [STATE-001–005](../../spec/03-zustand.md) | `fields.dart`, `tool_form.dart` | `tool_form_test.dart`, `fields_test.dart` |
| Records, Schlüssel | [STATE-006–011](../../spec/03-zustand.md) | `key_value_store.dart`, `tabs_controller.dart` | `tabs_controller_test.dart` |
| Tabs | [STATE-012–016](../../spec/03-zustand.md), [STATE-032/033](../../spec/03-zustand.md) | `tabs_controller.dart`, `tab_host.dart` | `tabs_controller_test.dart`, `tabs_close_regression_test.dart`, `app_test.dart` |
| Verlauf, Zähler | [STATE-041](../../spec/03-zustand.md), [STATE-015](../../spec/03-zustand.md), [STATE-023](../../spec/03-zustand.md), [STATE-025](../../spec/03-zustand.md) | `history.dart`, `usage.dart`, `tool_page.dart` | `history_test.dart`, `app_test.dart` |
| Favoriten | [STATE-034](../../spec/03-zustand.md) | `favorites.dart` | `app_test.dart` |
| Standardformat | [STATE-035](../../spec/03-zustand.md) | `tool_form.dart`, `tab_host.dart` | `tool_form_test.dart`, `app_test.dart` |
| UI-Sicht | [06-zustand.md](../../../ui/doc/spec/06-zustand.md) (ST-100 bis ST-137) | [UI-Handbuch: Bildschirme](ui/50-bildschirme.html) | – |

Anforderungen: [U2, U3, U4](../../anforderungen.md). Weiter mit [Kapitel 35](35-navigation.md): Wie kommt ein
Link in genau diese Werte-Map hinein?

## 15. Persistenz im Detail (Review R6)
> **Änderung (Review R6):** Neuer Abschnitt auf Wunsch der Maintainer (R6-Punkt 22). Er erklärt von Anfang an, was gespeichert wird, wo es liegt und was bei Fehlern passiert. Verbindlich: [STATE-040](../../spec/03-zustand.md) bis [STATE-048](../../spec/03-zustand.md), [ADR-0050](../../adr/ADR-0050-persistenz-einheitlich-shared-preferences.md), [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md), [Spike S-13](../../spikes/README.md).

**Worum es geht und was du danach kannst.** Du weißt danach, welche Daten die App speichert und unter welchem Schlüssel, warum alle Plattformen dasselbe Paket benutzen, wie es auf Android, iOS und im Browser abgelegt wird (soweit belegt), wie alte Daten der Version 3 übernommen werden, wie sich Verlauf und Zwischenablage selbst aufräumen, was bei einem Schreibfehler passiert und wie du einen neuen Schlüssel anlegst.

### 15.1 Die Schichten der Persistenz
```mermaid
%% caption: Schichten der Persistenz. Stores und Widgets sprechen nur mit dem Port KeyValueStore, nur der Adapter kennt das Paket.
flowchart TB
  W["Widgets und Controller: TabsController, ToolPage, SettingsPage"]
  S["Stores im App- und Kern-Code: HistoryStore, UsageStore, ClipboardService, FavoritesStore, RetentionSettings"]
  P["Port KeyValueStore (gcw_core)"]
  A["Adapter PrefsKeyValueStore (gcw_app, einzige Datei mit dem Paket)"]
  L["shared_preferences mit SharedPreferencesWithCache"]
  O["Plattform: Android, iOS, Web"]
  W --> S
  S --> P
  P --> A
  A --> L
  L --> O
```
*Eine Aussage: Wer speichert, kennt nur den Port. Das Paket lässt sich austauschen, ohne Stores oder Widgets zu ändern (Szenario 14).*

### 15.2 Was gespeichert wird
Alle Werte stehen als **Text** (oder Textliste) unter einem Schlüssel `v1/<bereich>/…`. Strukturierte Daten stehen als JSON-Text im Umschlag `{"v": <Version>, "data": {…}}` ([STATE-006](../../spec/03-zustand.md), [STATE-008](../../spec/03-zustand.md)).

| Daten | Schlüssel | Form | Regel |
|---|---|---|---|
| Tabs | `v1/tabs/index` (Reihenfolge), `v1/tabs/<id>` (ein Satz je Tab), `v1/tabs/active`, `v1/tabs/preview` | Satz `{v:2, data:{frames:[{toolId, values}…], resultPreview?}}`; `v:1` `{toolId, values}` wird als Stapel mit einem Frame gelesen | [STATE-043](../../spec/03-zustand.md), [STATE-044](../../spec/03-zustand.md) |
| Verlauf | `v1/history/index` (IDs, neueste zuerst), `v1/history/<id>` | Index plus ein Satz je Eintrag | [STATE-038](../../spec/03-zustand.md) |
| App-Zwischenablage | `v1/tool_data/clipboard` | **ein** Satz mit allen Einträgen `{id, text, created}` | [STATE-039](../../spec/03-zustand.md) |
| Einstellungen | `v1/settings/locale`, `theme`, `font.level`, `coord.default`, `history.keep_days`, `history.keep_entries`, `clipboard.keep_days`, `clipboard.keep_entries` | Text | [STATE-041](../../spec/03-zustand.md) |
| Favoriten | `v1/favorites` | Liste von Tool-IDs (eine Menge, keine eigene Reihenfolge) | [STATE-034](../../spec/03-zustand.md) |
| Nutzung | `v1/usage/<toolId>` | Satz `{count, lastUsed}` je Tool | [STATE-023](../../spec/03-zustand.md) |
| Migration | `gcw.legacy_migration_done` | Marker (nie ändern) | [STATE-046](../../spec/03-zustand.md) |

**Nicht** gespeichert werden: das Ergebnis eines Laufs (wird berechnet; nur die `resultPreview` als Text für die Tab-Vorschau), Dateien und Bytes (`FileValue` liegen im Arbeitsspeicher je Tab, [Kapitel 26](26-dateien-bilder-teilergebnisse.md)) und Geheimnisse (es gibt keine, [ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)). Mit Build-Kanälen (Gold, Nightly) steht vor jedem Schlüssel ein Präfix wie `gold/`.

Ein Tab-Satz sieht so aus (Tool zu Tool: zwei Frames, `values` je Frame):

```json
{ "v": 2,
  "data": {
    "frames": [
      { "toolId": "alphabet_values", "values": { "input": "HELLO" } },
      { "toolId": "rotation_rot13",  "values": { "input": "HELLO", "mode": "encode" } }
    ],
    "resultPreview": "URYYB" } }
```

### 15.3 Warum `shared_preferences` auf allen Plattformen
[ADR-0050](../../adr/ADR-0050-persistenz-einheitlich-shared-preferences.md) und [STATE-045](../../spec/03-zustand.md): **Ein** Paket, **ein** Adapter, kein `kIsWeb`-Zweig. Gründe in einfachen Worten:

- **Es reicht.** Alle Werte sind kleine Texte; es gibt keine Abfragen und keine Beziehungen. Eine Datenbank wäre mehr Technik, mehr Abhängigkeiten und mehr Wartung für ein kleines Team.
- **Es ist Flutter-Bordmittel** (Flutter-Team gepflegt, Android, iOS und Web abgedeckt), also das geringste Abhängigkeitsrisiko ([DEP-Regeln](../../spec/10-abhaengigkeiten.md), [Kapitel 75](75-abhaengigkeiten.md)).
- **`SharedPreferencesWithCache`** hält alle Werte im Arbeitsspeicher: Lesen ist sofort, Schreiben geht an die Plattform. Es braucht keine `allowList`, weil die Schlüssel dynamisch sind (`v1/tabs/<id>`).
- **Der Port bleibt.** Reicht es einmal nicht (siehe 15.8), tauscht man den Adapter, nicht den Rest.

Verworfen: eine Datenbank für alles (zu schwer), `flutter_secure_storage` (nicht nötig, nichts ist geheim) und getrennte Wege je Plattform (doppelte Fehlerquellen).

### 15.4 Wie es auf den Plattformen abgelegt wird
Quelle: Spike S-13 (Dokumentation der Plattformpakete; ein Nachbau des Plugin-Musters in Chrome und eine Teilmessung auf Android). **Unverifiziert:** das genaue Dateiformat auf Android und iOS, und iOS, Firefox und Safari wurden nicht gemessen.

| Plattform | Wo liegt es | Was belegt ist |
|---|---|---|
| Android | Android-`SharedPreferences` (eine XML-Datei) | Das alte API schreibt mit `fsync` je Schreibvorgang; Teilmessung: 9,3 ms je Satz bei 1.000 Sätzen |
| iOS | `NSUserDefaults` | nur laut Paketdokumentation, nicht gemessen |
| Web | `localStorage` des Browsers (Schlüssel mit Präfix `flutter.`) | Grenze bei etwa 5.081 Sätzen à 1 KiB (`QuotaExceededError`), Quote etwa 4,7 MB |

Das Paket warnt selbst: Schreiben darf asynchron auf die Platte gehen, nach der Rückgabe gibt es keine Garantie, und es ist „nicht für kritische Daten“. Für GC Wizard (Eingaben, Verlauf, Einstellungen) ist das vertretbar; ein verlorener Verlaufseintrag ist ärgerlich, kein Schaden.

### 15.5 Eingabe speichern und nach dem Neustart wiederherstellen
```mermaid
%% caption: Eingabe speichern und nach dem Neustart wiederherstellen. Geschrieben wird entprellt, gelesen beim Start.
sequenceDiagram
  participant U as Nutzer
  participant F as ToolForm
  participant T as TabsController
  participant K as KeyValueStore
  participant D as Plattform
  U->>F: tippt in ein Feld
  F->>T: snapshotTab(tabId, values) (entprellt)
  T->>K: writeString("v1/tabs/tabId", Satz v2)
  K->>D: setString (Fehler wird zu error_storage_write)
  Note over U,D: App wird beendet und neu gestartet
  T->>K: readString("v1/tabs/index")
  K-->>T: Liste der Tab-IDs
  T->>K: readString("v1/tabs/tabId")
  K-->>T: Satz v2
  T->>F: Frames und Werte wiederherstellen
  F-->>U: Eingabe ist wieder da
```
*Eine Aussage: Geschrieben wird je Tab ein kleiner Satz, nicht der ganze Zustand; kaputte Sätze werden beim Lesen übersprungen.*

Geschrieben wird nicht bei jedem Tastendruck, sondern nach einer kurzen Pause ([Abschnitt 7.5](#75-eingabe-speichern-entprellt-nicht-bei-jedem-tastendruck)). Beim Wechsel der App in den Hintergrund (`paused`, `hidden`, `detached`) schreibt der Host offene Änderungen noch einmal ([STATE-022](../../spec/03-zustand.md)).

### 15.6 Migration der Legacy-Schlüssel
Die Version 3 speichert mit der **alten** API `SharedPreferences.getInstance()`; die neue API (`SharedPreferencesWithCache`) liest dieselben Daten nicht automatisch. Beim ersten Öffnen läuft deshalb **einmal** `migrateLegacyPrefs()` ([`prefs_key_value_store.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_app/lib/src/prefs_key_value_store.dart), [STATE-046](../../spec/03-zustand.md)):

1. Die Paketfunktion kopiert alle alten Schlüssel in die neue API und setzt den Marker `gcw.legacy_migration_done` (sie ist dadurch wiederholbar und kopiert nur, sie löscht nichts).
2. `migrateLegacyPrefs` **prüft** danach jeden alten Wert gegen die neue API und liefert einen `LegacyMigrationReport` (`legacyKeys`, `missing`, `removed`).
3. Alte Schlüssel werden **nur** mit `removeLegacy: true` gelöscht, und nur wenn nichts fehlt. Die App setzt das erst, wenn auch die Schema-Migration ([STATE-017](../../spec/03-zustand.md), die Umbenennung der etwa 42 alten Schlüssel auf `v1/…`) fehlerfrei lief.

**Offen (Q-32):** Der Test belegt nur die Mock-Plattform (Schlüssel danach ohne `flutter.`). Wie `getKeys()` das Präfix `flutter.` auf Android, iOS und Web zurückgibt, ist **nicht** an echten 3.x-Daten geprüft. Ebenfalls im Prototyp **noch nicht** vorhanden: die Schema-Migration und der Aufruf mit `removeLegacy: true`. Vor dem Einsatz mit echten Nutzerdaten prüfen.

### 15.7 Aufräumen nach Tagen oder Einträgen
Verlauf und App-Zwischenablage haben **keine** feste Obergrenze ([ADR-0043](../../adr/ADR-0043-vereinfachungen-ohne-limits-und-geheimnisse.md)). Stattdessen räumen sie sich nach zwei Einstellungen je Bereich auf ([STATE-041](../../spec/03-zustand.md), [STATE-042](../../spec/03-zustand.md)):

| Einstellung | Bedeutung | Standard (ANNAHME [A-25](../../offene-fragen.md)) |
|---|---|---|
| `keepDays` | älter als X Tage fällt weg | Verlauf 30, Zwischenablage 7 |
| `keepEntries` | jenseits der neuesten Y Einträge fällt weg | 0 (aus) |

`0` heißt „dieses Kriterium aus“. Ein Eintrag wird entfernt, wenn er zu alt **oder** nicht unter den neuesten Y ist. Die Regel ist die reine Funktion `retentionDrops(...)` im Kern ([`retention.dart`](https://github.com/S-Man42/GCW4.0/blob/main/prototype/packages/gcw_core/lib/src/retention.dart)) mit injizierbarer Uhr, deshalb ohne echte Wartezeit testbar. Aufgerufen wird sie **beim App-Start** und **nach einer Änderung der Einstellung** (ANNAHME [A-26](../../offene-fragen.md)), nicht bei jedem Hinzufügen (`AppServices.cleanUp`, `saveRetention`). Tabs werden nie aufgeräumt ([STATE-016](../../spec/03-zustand.md) ENTFALLEN). Die Schlüssel der Einstellungen stehen in 15.2.

`HistoryStore.add` lädt dabei **nicht** den ganzen Verlauf neu ([STATE-047](../../spec/03-zustand.md)): Er hält den Index im Speicher und schreibt nur den neuen Satz plus den Index. Der Grund sind die Messungen aus S-13 (10.000 Einträge: 1,4 bis 3,5 s je `add` bei Voll-Reload).

### 15.8 Fehlerfall: `error_storage_write`
Der Browser kann „Speicher voll“ melden (`QuotaExceededError`), auf dem Gerät kann die Platte voll sein. Der Adapter fängt bei **jedem Schreibaufruf** jeden Fehler des Plugins und wirft stattdessen `AppException('error_storage_write', kind: ErrorKind.io)` ([STATE-040](../../spec/03-zustand.md)). Der Fehler wird **nie verschluckt**: Er läuft bis `PlatformDispatcher.onError` und zeigt den Fehlerdialog ([Kapitel 40](40-fehler.md), Abschnitt 9). Die App setzt kein eigenes Limit und löscht nichts heimlich.

> Im Prototyp ist dieser Pfad per Test belegt (`persistence_test.dart`, Fake-Plugin, das beim Schreiben wirft). Gegen eine echte Browser-Quote ist er **nicht** getestet.

**Web-Quota.** Die Browser-Grenze liegt bei etwa 4,7 bis 5 MB. Ein normaler Nutzer erreicht sie nicht; der Verlauf räumt sich nach 30 Tagen auf. Wird sie doch erreicht, kommt es erst dann zu einem neuen ADR mit einem `RecordStore` (IndexedDB; laut S-13 ca. 10,7 GB laut `estimate()`), nicht vorher ([STATE-048](../../spec/03-zustand.md)).

### 15.9 Austauschpunkt `KeyValueStore`
Der Port ist `abstract interface class KeyValueStore` mit `readString`, `writeString`, `readStringList`, `writeStringList`, `remove` und `keys` ([Abschnitt 4](#4-der-speicher-port-keyvaluestore-und-sein-adapter)). Zum Austauschen (Szenario 14):

1. neue Klasse, die `KeyValueStore` implementiert (zum Beispiel für IndexedDB),
2. im Composition Root (`AppServices`/`main.dart`) statt `PrefsKeyValueStore` übergeben,
3. fertig: Stores, Widgets und Tests (`InMemoryKeyValueStore`) bleiben unverändert.

### 15.10 So legst du einen neuen Schlüssel an
1. **Bereich und Name wählen:** `v1/<bereich>/<name>`; den Bereich nur neu anlegen, wenn kein vorhandener passt.
2. **Form wählen:** einfacher Wert → Text; mehrere zusammengehörende Werte → Satz `{v, data}` (nie ein riesiger Sammelsatz, [Abschnitt 5.3](#53-warum-kein-großes-json)).
3. **Lesen tolerant:** fehlt der Wert oder ist er kaputt, gilt ein Standard bzw. wird der Satz übersprungen, nicht erfunden ([STATE-038](../../spec/03-zustand.md)).
4. **Nur über den Port** lesen und schreiben, nie das Paket importieren ([ARCH-023](../../spec/18-architekturqualitaet.md)).
5. **Test** mit `InMemoryKeyValueStore`; Schreibfehler mit dem Fake-Plugin.
6. **Aufräumen bedenken:** wächst der Bereich unbegrenzt? Dann `keepDays`/`keepEntries` wie beim Verlauf.
7. Neuer Schlüssel in die Tabelle 15.2 und in die Spezifikation ([STATE-008](../../spec/03-zustand.md)) eintragen.

### 15.11 Häufige Fehler
| Fehler | Folge | Richtig |
|---|---|---|
| `shared_preferences` direkt in einem Widget oder Store importieren | Austausch und Tests werden schwer; Architekturtest schlägt an | nur über `KeyValueStore` |
| Alles in einen Schlüssel `appstate` schreiben | jede Änderung schreibt alles; ein Fehler zerstört alles | ein Satz je Tab, je Verlaufseintrag |
| Schreibfehler abfangen und ignorieren | Daten gehen still verloren | typisierten Fehler weiterreichen ([ERR-002](../../spec/06-fehler.md)) |
| Aufräumen bei jedem `add` | Verlauf wird bei jedem Eintrag komplett gelesen | nur beim Start und nach Einstellung |
| Alte 3.x-Schlüssel sofort löschen | bei einem Fehler in der Migration sind die Daten weg | erst `removeLegacy: true` nach geprüftem Bericht |
| Neue Version des Satzes ohne `v` erhöhen | alte Sätze werden falsch gelesen | `v` erhöhen, alte Version weiter lesen (wie `v:1` bei Tabs) |
| `TabSnapshot.assets` (Dateien) mitspeichern | RAM-Daten gehören nicht in den Speicher | nur IDs und Werte ([STATE-043](../../spec/03-zustand.md)) |
