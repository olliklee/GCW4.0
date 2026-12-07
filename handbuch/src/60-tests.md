# 60 · Tests: Logik, UI, Architektur
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: Q2, Q3, Q1, Q4
Verbindlich: [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-001 bis TEST-030), [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-001 bis ARCH-003), [`spec/12-checklisten.md`](../../spec/12-checklisten.md) (CHK-008, CHK-023), [ADR-0009](../../adr/ADR-0009-teststrategie.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Dieses Kapitel erklärt, wie im Neubau getestet wird und warum die Tests so aufgebaut sind. Du lernst die vier
Testebenen kennen, schreibst einen Logiktest mit den Hilfsfunktionen `runOk` und `runErr`, baust eine
Falltabelle aus Records, öffnest ein Tool in einem UI-Test mit `pumpTool` und verstehst, welche Regeln die
Architekturtests automatisch bewachen. Am Ende kannst du für ein neues Tool die Logik und die Oberfläche testen
(Szenario 12 der Abnahme) und weißt, wie alte Tests aus dem Bestand, zum Beispiel die des Formelrechners, in den
Neubau wandern. Die Fehlerbehandlung, die du hier testest, steht in [Kapitel 42](40-fehler.md), die Tool-Arten in
[Kapitel 31](12-tool-modell.md), der Server in [Kapitel 61](65-server.md).

## 1. Warum die Tests im Neubau anders aussehen
Ein Test ist ein kleines Programm, das ein anderes Programm ausführt und prüft, ob das Ergebnis stimmt. Ohne Tests
bemerkt niemand, wenn eine Änderung etwas zerstört. Im Bestand gibt es dafür zwei Probleme, die in
[`bestand.md`](../../bestand.md) gemessen sind.

Erstens gibt es **keine aktiven UI-Tests**. Die beiden einzigen `testWidgets`-Aufrufe sind auskommentiert, und der
Test-Helfer `test_widget_utils.dart` ist ebenfalls auskommentiert. Ob ein Flutter-Update oder eine Änderung an einem
zentralen Widget irgendein Tool zerstört, merkt man erst, wenn eine Nutzerin es meldet ([Q2](../../anforderungen.md)).

Zweitens stammen die 874 Logiktests aus der „ROT-13-Zeit“: Sie sind als `List<Map<String, Object?>>` geschrieben,
laufen oft mit `flutter_test`, obwohl sie reine Logik prüfen, und verstecken Tippfehler in Schlüsselnamen bis zur
Laufzeit ([Q3](../../anforderungen.md)).

Der Neubau löst beides mit drei Entscheidungen. Alle Tools laufen durch **einen** Einstieg (`ToolEntry.runValues`),
darum kann ein einziger Helfer jedes Tool testen. Alle Tool-Oberflächen entstehen aus **Daten** (`FieldSpec`),
darum kann ein einziger generischer Test jedes Tool öffnen. Und die Architekturregeln stehen nicht nur im Text,
sondern werden von Tests geprüft, die bei einem Verstoß rot werden ([ADR-0009](../../adr/ADR-0009-teststrategie.md)).

## 2. Die Testebenen
Die Spezifikation verlangt vier Ebenen ([TEST-001](../../spec/08-tests.md)): Kern-Unit-Tests, Contract-Tests,
Widget-Tests und Architektur-/Integrationstests. Jede Ebene beantwortet eine andere Frage und kostet
unterschiedlich viel Laufzeit. Je weiter unten du testest, desto schneller und genauer ist der Test.

```mermaid
%% caption: Die vier Testebenen. Unten laufen viele schnelle Tests ohne Flutter, oben wenige, die das Zusammenspiel prüfen.
flowchart TB
  A["Architektur und Integration: Importregeln, Generator-Drift, Texte"]
  B["Widget-Tests: ganze Tool-Seite oder ganze App in der Test-Umgebung"]
  C["Contract-Tests: gleiche Eingabe in Kern, UI und REST"]
  D["Kern-Unit-Tests: Logik, Feldprüfung, Parser, ohne Flutter"]
  D --> C
  C --> B
  B --> A
```

Die folgende Tabelle ordnet jeder Ebene zu, was der Prototyp heute enthält. Die Zahlen sind der Stand dieses
Handbuchs (Kern 78, Server 22, App 62 Tests, 11 Tools).

| Ebene | Frage | Dateien im Prototyp | Paket |
|---|---|---|---|
| Kern-Unit | Rechnet die Logik richtig, prüft der Kern jede Eingabe? | `rot13_test.dart`, `base64_test.dart`, `fields_test.dart`, `family_coords_test.dart`, `flag_asset_test.dart` | `gcw_core` (`dart test`) |
| Contract | Liefert dieselbe Eingabe überall dasselbe Ergebnis? | `gcw_server/test/api_test.dart` (HTTP gegen denselben Kern); ein einzelner Test über alle drei Wege fehlt noch | `gcw_server` |
| Widget | Baut die Seite, zeigt sie Ergebnis und Fehler, überlebt der Tab einen Neustart? | `field_renderer_test.dart`, `tool_form_test.dart`, `app_test.dart`, `tabs_controller_test.dart`, `tabs_close_regression_test.dart`, `deeplink_test.dart`, `history_test.dart` | `gcw_app` (`flutter test`) |
| Architektur | Hält der Code die Regeln der Spezifikation ein? | `architecture_test.dart` (Kern und Server), `architecture_app_test.dart`, `registry_coverage_test.dart`, `members_consistency_test.dart` | alle drei |

Warum liegt die Logik-Ebene in einem Paket ohne Flutter? Der Kern `gcw_core` hängt von keinem Flutter-Paket ab
([TEST-003](../../spec/08-tests.md), [ARCH-002](../../spec/18-architekturqualitaet.md)). Seine Tests laufen deshalb mit
`package:test` und `dart test` in wenigen Sekunden, ohne Emulator und ohne Fenster. Ein Widget-Test dagegen baut
einen Teil der App in einer simulierten Umgebung und braucht `flutter test`.

## 3. Logiktests: ein Tool wie ein Server aufrufen
### 3.1 Der Helfer `runOk` und `runErr`
Ein Logiktest soll prüfen, was ein Nutzer oder der Server erlebt, nicht eine interne Funktion. Darum ruft er das
Tool über dieselbe Methode auf wie App und Server: `ToolEntry.runValues`. Diese Methode prüft zuerst die Rohwerte
gegen die Feldbeschreibung, baut dann das Modell und führt die Tool-Art aus ([Kapitel 31](12-tool-modell.md)).
Der Test bekommt dadurch die Feldprüfung geschenkt: Ein Tippfehler im Feldnamen fällt sofort als
`error_field_unknown` auf, statt dass ein Test grün bleibt, der etwas anderes prüft.

Die Hilfsfunktionen stehen einmal für alle Tests in `packages/gcw_core/test/support/run_tool.dart`:

```dart
// packages/gcw_core/test/support/run_tool.dart
/// Führt das Tool aus und liefert das letzte Ereignis.
Future<RunEvent> runTool(String id, Map<String, Object?> values) async {
  final entry = toolEntries.firstWhere((e) => e.id == id);
  final events = await entry
      .runValues(values, RunContext(catalogs: catalogs))
      .toList();
  return events.last;
}

/// Erwartet Erfolg und liefert die Ausgabe.
Future<ToolOutput> runOk(String id, Map<String, Object?> values) async {
  final event = await runTool(id, values);
  expect(event, isA<RunDone>(), reason: '$event');
  return (event as RunDone).output;
}

/// Erwartet einen erwarteten Fehler und liefert ihn.
Future<AppException> runErr(String id, Map<String, Object?> values) async {
  final event = await runTool(id, values);
  expect(event, isA<RunError>(), reason: '$event');
  return (event as RunError).error;
}
```

Zum Lesen: `toolEntries` ist die generierte Liste aller Tools ([Kapitel 33](15-generator.md)). `runValues` liefert einen
`Stream<RunEvent>`, also eine Folge von Ereignissen. Das Ende ist genau ein Ereignis:
`RunDone` mit der Ausgabe oder `RunError` mit dem Fehler ([Kapitel 45](45-jobs.md)). Darum liest der Helfer
`events.last`. `runOk` erwartet ein `RunDone` und gibt die Ausgabe zurück, `runErr` erwartet ein `RunError` und gibt
die `AppException` zurück. Der `reason`-Parameter von `expect` erscheint in der Fehlermeldung des Tests und zeigt,
welches Ereignis stattdessen kam.

Ein Test sieht damit so aus (aus `family_coords_test.dart`):

```dart
// packages/gcw_core/test/family_coords_test.dart
test('Wert nicht in der Folge -> error_value_not_in_sequence', () async {
  final error = await runErr('number_sequences', {
    'member': 'primes',
    'query': 'find',
    'value': 12,
  });
  expect(error.code, 'error_value_not_in_sequence');
});
```

Beachte, was hier **nicht** steht: kein Vergleich mit einem Fehlertext. Ein erwarteter Fehler wird über seinen
`code` geprüft ([TEST-007](../../spec/08-tests.md)). Der Code ist ein stabiler Schlüssel, der Text dagegen hängt von
der Sprache ab und ändert sich bei jeder Übersetzungskorrektur. Im UI-Test prüfst du den übersetzten Text am Feld, im
Logiktest nur den Code ([TEST-020](../../spec/08-tests.md): Logiktests kommen ohne Locale aus).

Ein häufiges Missverständnis: `runErr` prüft nur **erwartete** Fehler (`RunError`). Wirft ein Tool unerwartet eine
Exception, schlägt der Test mit der Exception selbst fehl, und das ist gewollt, denn eine ungefangene Exception ist ein
Programmfehler ([Kapitel 42](40-fehler.md)).

### 3.2 Falltabellen als Records
Viele Tests prüfen dieselbe Funktion mit vielen Eingaben. Dafür schreibt man eine **Falltabelle**: eine Liste, in der
jede Zeile Eingabe und erwartetes Ergebnis nebeneinander zeigt. Der Neubau schreibt diese Tabellen mit **Records**
([TEST-026](../../spec/08-tests.md)). Ein Record ist ein kleiner, unveränderlicher Wertverbund mit benannten Feldern
(`(name: 'x', input: 'y')`). Mit einem `typedef` bekommt er einen Namen:

```dart
// packages/gcw_core/test/rot13_test.dart
typedef Rot13Case = ({String name, String input, String mode, String expected});

final cases = <Rot13Case>[
  (name: 'encode: Hello -> Uryyb', input: 'Hello', mode: 'encode', expected: 'Uryyb'),
  (name: 'decode: Uryyb -> Hello', input: 'Uryyb', mode: 'decode', expected: 'Hello'),
  (name: 'decode: nop -> abc', input: 'nop', mode: 'decode', expected: 'abc'),
  (name: 'Sonderzeichen bleiben', input: 'a-b!', mode: 'encode', expected: 'n-o!'),
];

for (final c in cases) {
  test(c.name, () async => expect(await run(c.input, c.mode), c.expected));
}
```

(Der Prototyp bricht die Zeilen für die Formatierung auf mehrere Zeilen um; der Inhalt ist derselbe.)

Der Vorteil gegenüber dem Bestand zeigt sich an einem Tippfehler. Im Bestand schreibt man
`{'inpt': 'Hello', 'expected': 'Uryyb'}`; der Fehler fällt erst zur Laufzeit auf und sieht dann wie ein Fehler im Tool
aus. Bei einem Record meldet schon der Compiler, dass es `inpt` nicht gibt.

```dart
// falsch: untypisierte Tabelle, Tippfehler fällt erst zur Laufzeit auf
final cases = <Map<String, Object?>>[
  {'inpt': 'Hello', 'mode': 'encode', 'expected': 'Uryyb'},
];

// richtig: Record mit Namen, der Compiler prüft Feldnamen und Typen
final cases = <Rot13Case>[
  (name: 'encode: Hello -> Uryyb', input: 'Hello', mode: 'encode', expected: 'Uryyb'),
];
```

Fünf Regeln gehören zur Falltabelle:

| Regel | Was sie verlangt | Warum |
|---|---|---|
| [TEST-026](../../spec/08-tests.md) | Neue oder inhaltlich geänderte Tabellen sind typisiert (Record oder Klasse). Bestehende `Map`-Tabellen bleiben, bis jemand sie ohnehin anfasst. | Ein Massenumbau über Hunderte Dateien würde Review-Kapazität verbrennen. |
| [TEST-027](../../spec/08-tests.md) | Jeder Eintrag ist ein **eigener** `test(...)`. Eine Schleife *innerhalb* eines Tests ist unzulässig. | Bei einem Fehler stoppt sonst der ganze Test, und `--plain-name` kann einen einzelnen Fall nicht auswählen. |
| [TEST-028](../../spec/08-tests.md) | Der Testname nennt Fall und Erwartung knapp, zum Beispiel `A+B -> 23`. | Die Fehlerliste soll ohne Aufklappen verständlich sein. |
| [TEST-029](../../spec/08-tests.md) | Widget-Fälle nutzen möglichst `testWidgets(..., variant: ValueVariant<T>)`. | Flutter setzt je Variante Baum und Zustand zurück, die Fälle beeinflussen sich nicht. |
| [TEST-030](../../spec/08-tests.md) | Tabellen über etwa 100 Zeilen liegen als `*_cases.dart` neben dem Test und enthalten nur Daten. | Der Test bleibt lesbar, die Daten sind austauschbar (z. B. Bestandsdaten). |

Beachte den Unterschied zwischen Schleife außerhalb und innerhalb: `for (final c in cases) { test(...) }` ist
erlaubt, weil jede Runde einen eigenen Test **registriert**. Verboten ist ein einzelnes `test(...)`, das innen über
alle Fälle läuft.

Die Feldprüfung hat eine eigene Falltabelle, die zeigt, wie man zwei Erwartungen in einem Record trägt (`code: null`
heißt „gültig“):

```dart
// packages/gcw_core/test/fields_test.dart
typedef FieldCase = ({String name, FieldKind kind, Object? raw, String? code});

(name: 'Integer 1.5', kind: const IntegerFieldKind(), raw: 1.5, code: 'error_field_integer'),
(name: 'Integer < min', kind: const IntegerFieldKind(min: 0), raw: -1, code: 'error_field_range'),
```

Dazu gehören die Tests der Erweiterungspunkte in derselben Datei: Einheiten (`100 °C = 212 °F`, Faktor plus Offset),
Konstanten, Alphabete und die Reihenfolge der Gruppen (`order`, dann `id`, [T3](../../anforderungen.md)).

### 3.3 Tests, die den Tool-Vertrag belegen
Zwei Tests in `rot13_test.dart` prüfen keine Rechnung, sondern den Vertrag: Das Tool ist ein `CodecTool` und die
Definition erlaubt die Schlüssel `input` und `mode` (T5, [Kapitel 31](12-tool-modell.md)); ohne `mode` gilt sichtbar
`encode`. Ein dritter prüft, dass ein Zeitlimit ein typisierter Fehler ist (`AppException.limit(kind: LimitKind.time)`).
`base64_test.dart` zeigt zusätzlich den Fehlerpfad eines Codecs: Ungültige Eingabe beim Dekodieren liefert
`error_base64_invalid` und wirft nicht.

`family_coords_test.dart` prüft die Familie der Zahlenfolgen über alle Mitglieder und beide Abfragen (`nth`,
`find`) in einer Falltabelle ([TEST-010](../../spec/08-tests.md), T4). Ein Test, der zwei Erweiterungspunkte
zusammenführt, ist `members_consistency_test.dart`: Er stellt sicher, dass die Daten (`members_data.dart`) und die
Funktionen (`members.dart`) einer Familie dieselben IDs führen und jedes Label im englischen Textkatalog steht
([Kapitel 51](21-familien.md)).

## 4. UI-Tests: eine Tool-Seite ohne Gerät öffnen
### 4.1 Flutter-Testbegriffe für den Einstieg
Ein **Widget-Test** baut Teile einer Flutter-App in einer Test-Umgebung auf, ohne Gerät und ohne echtes Fenster. Du
brauchst fünf Begriffe:

| Begriff | Bedeutung |
|---|---|
| `testWidgets` | Wie `test`, aber mit einem `WidgetTester`, der die App bedient. |
| `tester.pumpWidget(w)` | Baut das Widget `w` und zeichnet den ersten Frame. |
| `tester.pump()` / `pumpAndSettle()` | `pump` zeichnet einen Frame, `pumpAndSettle` wartet, bis keine Animation und kein Timer mehr läuft. |
| `find.byKey` / `find.text` | Sucht ein Widget über seinen `Key` bzw. seinen sichtbaren Text. |
| `expect(finder, findsOneWidget)` | Prüft, wie viele Treffer es gibt. |

Warum sucht man bevorzugt über `Key`? Ein Text ändert sich mit der Sprache und mit jeder Umformulierung, ein Schlüssel
wie `field:input` bleibt. Die Konvention des Prototyps: Jedes Eingabefeld hat den Schlüssel `field:<id>`, der Knopf
„Berechnen“ heißt `run`, „Abbrechen“ heißt `cancel`, der Stern `favorite`. Du kannst die Konvention in
`packages/gcw_app/lib/src/fields/field_renderer.dart` nachlesen.

### 4.2 Der Harnisch `pumpTool` und `pumpApp`
Ein Harnisch (englisch *harness*) ist eine Hilfsdatei, die den immer gleichen Aufbau für alle Tests enthält. Der
Neubau hat genau einen, `packages/gcw_app/test/support/pump.dart`. Die Regel lautet: UI-Tests eines Tools nutzen
`pumpTool`, Tests des Rahmens nutzen `pumpApp`, und ein eigenes `MaterialApp`-Setup im Test ist unzulässig
([TEST-005](../../spec/08-tests.md)).

```dart
// packages/gcw_app/test/support/pump.dart
/// Startet die ganze App.
Future<AppServices> pumpApp(
  WidgetTester tester, {
  Size size = const Size(500, 1500),
  AppServices? services,
}) async {
  setSurface(tester, size);
  final used = services ?? inMemoryServices();
  await tester.pumpWidget(PrototypeApp(services: used));
  await tester.pumpAndSettle();
  return used;
}

/// Zeigt genau eine Tool-Seite, wie der Rahmen sie zeigen würde.
Future<void> pumpTool(
  WidgetTester tester,
  String id, {
  Map<String, Object?> values = const {},
  AppServices? services,
  String locale = 'en',
}) async {
  setSurface(tester, const Size(500, 1400));
  final used = services ?? inMemoryServices();
  final entry = await used.loadTool(id);
  await tester.pumpWidget(
    AppScope(
      locale: locale,
      themeMode: ThemeMode.light,
      fontLevel: FontSizeLevel.medium,
      onLocaleChanged: (_) {},
      onThemeToggled: () {},
      onFontLevelChanged: (_) {},
      child: MaterialApp(
        home: Scaffold(
          body: ToolPage(entry: entry, services: used, initialValues: values),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
```

Der Parameter `values` setzt Startwerte, so als hätte die Nutzerin sie schon eingegeben (oder als käme ein Deeplink
mit Eingaben, [Kapitel 41](35-navigation.md)). Bei einer Familie wie den Zahlenfolgen gibst du damit das Mitglied vor
(`values: {'member': 'fibonacci'}`). Die Textsprache ist Englisch ([TEST-020](../../spec/08-tests.md)), damit Tests auf
jedem Rechner dieselben Texte sehen.

Beide Wege bauen ihre Dienste mit `inMemoryServices()` aus `test/support/test_services.dart`. Das ist die
Test-Variante der **Composition Root**, der einen Stelle, an der die App ihre Dienste zusammensteckt
([Kapitel 30](10-architektur.md)). Im Test sind die Dienste durch Fälschungen ersetzt:

```dart
// packages/gcw_app/test/support/test_services.dart
AppServices inMemoryServices({
  Clock? now,
  IdGenerator? newId,
  AssetSource? assets,
  KeyValueStore? storage,
}) {
  final store = storage ?? InMemoryKeyValueStore();
  var counter = 0;
  return AppServices(
    history: HistoryStore(store),
    usage: UsageStore(store),
    storage: store,
    assets: assets ?? const InMemoryAssetSource(),
    now: now ?? () => DateTime(2026, 1, 1),
    newId: newId ?? () => 'id-${++counter}',
    tools: toolDefinitions,
    loadTool: (id) async => toolEntries.firstWhere(
      (entry) => entry.id == id,
      orElse: () => throw UnknownToolException(id),
    ),
  );
}
```

Drei Dinge machen den Test deterministisch, also bei jedem Lauf gleich: ein Speicher im Arbeitsspeicher statt
`SharedPreferences`, eine feste Uhr (1. Januar 2026) und fortlaufende IDs (`id-1`, `id-2`, …). Dass diese Datei in
`test/` liegt und nicht in `lib/`, hat einen Grund, den der Kommentar im Code nennt: Die Produktions-App soll die
sofort geladene Registry `toolEntries` nicht referenzieren, sonst würde sie alle Tools beim Start laden und das
Lazy Loading im Web ([Kapitel 41](35-navigation.md)) wäre wirkungslos.

```mermaid
%% caption: Ablauf von pumpTool. Der Test baut die Dienste im Speicher, lädt den Tool-Eintrag und zeigt nur die Tool-Seite.
sequenceDiagram
  participant T as Test
  participant P as pumpTool
  participant S as inMemoryServices
  participant G as ToolPage
  participant K as Kern runValues
  T->>P: pumpTool(tester, divide)
  P->>S: Dienste im Speicher bauen
  S-->>P: AppServices mit Uhr und IDs
  P->>S: loadTool(divide)
  S-->>P: ToolEntry
  P->>G: pumpWidget(ToolPage)
  T->>G: enter(denominator, 0) und run
  G->>K: runValues(Rohwerte)
  K-->>G: RunError(error_divide_by_zero)
  G-->>T: Fehlertext am Feld und im Ergebnis
```

### 4.3 Die Kurzhelfer `enter`, `run`, `choose`
Drei kleine Funktionen in `pump.dart` bedienen die Seite wie ein Mensch. Sie kapseln die Schlüsselkonvention, damit
der Test lesbar bleibt:

```dart
// packages/gcw_app/test/support/pump.dart
/// Text in ein Feld schreiben (Schlüssel `field:<id>`).
Future<void> enter(WidgetTester tester, String fieldId, String text) =>
    tester.enterText(find.byKey(ValueKey('field:$fieldId')), text);

/// „Berechnen“ drücken und warten, bis alles fertig ist.
Future<void> run(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('run')));
  await tester.pumpAndSettle();
}

/// Eine Auswahl in einem Dropdown-Feld treffen (Beschriftung der Option).
Future<void> choose(WidgetTester tester, String fieldId, String label) async { /* ... */ }
```

`enter` schreibt Text in das Feld mit der ID `fieldId`. `run` tippt den Knopf mit dem Schlüssel `run` und wartet
dann. `choose` öffnet ein Auswahlfeld (Dropdown) und tippt die Option mit der angegebenen Beschriftung, zum Beispiel
`choose(tester, 'category', 'Temperature')`.

### 4.4 Der generische Test: ein neues Tool ist ohne Testcode abgedeckt
Der wichtigste UI-Test des Neubaus steht am Anfang von `field_renderer_test.dart` und hat keine einzige tool-spezifische
Zeile ([TEST-006](../../spec/08-tests.md)). Er geht durch **alle** Tools der Registry, öffnet jedes mit `pumpTool` und
sucht für jedes Feld sein Widget:

```dart
// packages/gcw_app/test/field_renderer_test.dart
group('jedes Tool rendert jedes Feld', () {
  for (final entry in toolEntries) {
    testWidgets(entry.id, (tester) async {
      final body = entry.definition.body;
      await pumpTool(
        tester,
        entry.id,
        // Familien: gleich das erste Mitglied öffnen, damit Felder sichtbar sind.
        values: {if (body is FamilyBody) memberKey: body.members.first.id},
      );
      expect(tester.takeException(), isNull);
      for (final field in body.fields) {
        final key = field.kind is CoordinateFieldKind
            ? 'field:format'
            : 'field:${field.id}';
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(key),
          ),
          findsWidgets,
          reason: '${entry.id}: ${field.id}',
        );
      }
    });
  }
});
```

Die Schleife läuft über `toolEntries`. Fügst du einen neuen Tool-Ordner hinzu und läufst den Generator
([Kapitel 33](15-generator.md)), erscheint das Tool in dieser Liste, und der Test prüft es automatisch mit. Dasselbe
gilt für ein Flutter-Update: Zerstört es ein zentrales Widget, etwa den `SegmentedButton` für Auswahlfelder, werden
alle Tools rot, die ihn nutzen. Das ist die Absicherung, die der Bestand nicht hat ([Q2](../../anforderungen.md)).
`tester.takeException()` liefert eine Exception, die während des Zeichnens aufgetreten ist, und muss `null` sein.

Warum `startsWith` statt Gleichheit? Dropdown-Felder tragen ihren aktuellen Wert im Schlüssel
(`field:category.length`), damit Flutter das Feld neu aufbaut, wenn das Formular den Wert von außen ändert. Das
Koordinatenfeld hat statt `field:<id>` die Teilschlüssel `field:format` und `field:<id>.latDeg` (siehe
[Kapitel 23](80-spezial.md)).

### 4.5 Fachliche UI-Tests je Tool
Im zweiten Teil derselben Datei steht je Tool ein Test, der ein typisches Verhalten prüft. Sie zeigen die Muster, die
du für dein Tool nachbaust:

| Muster | Beispiel in `field_renderer_test.dart` |
|---|---|
| Eingabe, Berechnen, Ausgabe prüfen | Base64: `enter(tester, 'input', 'abc')`, `run`, erwartet `YWJj` |
| Umschalter (Encode/Decode) | ROT-13: `tester.tap(find.text('Decode'))`, dann Eingabe `nop` ergibt `abc` |
| Fehler erscheint am Feld | Division: `denominator = 0` ergibt den Text zweimal (Ergebnis und Feld) |
| Familienmitglied und Abfrageart | Zahlenfolge: `values: {'member': 'fibonacci'}`, `Find value`, `55` ergibt `10` |
| Strenge Eingabeprüfung | Zahlenfolge: Position `1,5` ergibt „Please enter a whole number.“ |
| Abhängige Felder | Einheiten: Kategorie wechseln setzt die Einheiten neu |
| Fehler eines Ports | Flaggen: fehlendes Asset ergibt „The symbol table could not be loaded.“ |
| Lang laufender Job | Slow counter: Fortschrittsbalken sichtbar, `cancel` entfernt ihn |

Das Bild zeigt, was der Divisions-Test prüft: Der Fehlertext erscheint am Feld und in der Ergebniskarte. Die Logik
entscheidet nur *dass* ein Fehler vorliegt (`error_divide_by_zero`, `fields: {field: denominator}`), die Oberfläche
entscheidet *wie* er gezeigt wird ([Kapitel 42](40-fehler.md), [ERR-006](../../spec/06-fehler.md)).

!shot[proto](proto-divide-error "Division durch 0: Der Test prüft den Text am Feld Denominator und in der Ergebniskarte")

### 4.6 `ToolForm` ohne Widget-Baum testen
`tool_form_test.dart` prüft die Klasse `ToolForm` direkt, ohne einen einzigen Widget-Aufbau. `ToolForm` entscheidet,
welche Rohwerte der Kern bekommt. Ein Fehler dort würde in der App wie ein Fehler im Tool aussehen, deshalb hat die
Klasse eigene Tests: Startwerte der Definition sind sichtbar gesetzt, ein Kategoriewechsel setzt abhängige Einheiten
zurück, ein Komma wird zum Dezimalpunkt (`1,5` wird `1.5`), Unsinn (`abc`) bleibt als Text für den Kern und führt dort
zu `error_field_type`, ein Codec sendet `mode` und ein anderes Tool nicht ([TOOL-041](../../spec/02-tool.md)), und
das Standard-Koordinatenformat aus den Einstellungen gilt beim Öffnen. Faustregel: Alles, was man ohne Flutter prüfen
kann, prüft man ohne Flutter, denn der Test ist schneller und zeigt den Fehler genauer.

### 4.7 Rahmen-Tests mit `pumpApp`
`app_test.dart` startet die ganze App und prüft das Zusammenspiel: fünf Navigationsziele auf dem Handy und die
ausgeblendete Leiste im Tool, Gruppen in fester Reihenfolge, Öffnen ohne Tab und Kopie als Tab (die Kopie liegt hinter dem
Original, die Seite bleibt stehen), Tabs wechseln und schließen, Neustart (Startseite, Tab ist da), Favorit setzen,
Standard-Koordinatenformat, Verlauf, Sprache, Theme und Schriftgröße, die Seitenleiste auf breiten Fenstern und den globalen Fehlerhinweis mit Dialog. Den Neustart simuliert der
Test, indem er den Widget-Baum durch ein leeres Widget ersetzt und die App mit **denselben** Diensten neu baut:

```dart
// packages/gcw_app/test/app_test.dart (Ausschnitt aus 'Tab überlebt einen Neustart')
await tester.pumpWidget(const SizedBox());
await tester.pumpWidget(PrototypeApp(services: services));
await tester.pumpAndSettle();
// ui:ST-113: Startseite, der Tab ist geladen (Zähler 1); danach über „Tabs“ öffnen
expect(find.byType(NavigationBar), findsOneWidget);
// … Tabs-Sheet, Tab antippen
expect(find.text('Hello'), findsOneWidget);
```

Das ist Szenario 7 der Abnahme (Zustand nach App-Neustart, [Kapitel 40](30-zustand.md)). `tabs_controller_test.dart`
prüft den `TabsController` ohne Widgets (auch Neustart ohne angezeigten Tab, verworfene Vorschau), und `tabs_close_regression_test.dart` ist ein **Regressionstest**: Er
hält einen echten Fehler fest (ein geschlossener Tab überschrieb den Nachbarn, [STATE-033](../../spec/03-zustand.md)),
damit er nie wiederkommt. Wenn du einen Fehler findest, schreibe zuerst einen Test, der ihn zeigt, und behebe ihn dann.

## 5. Architektur-, Konsistenz-, Abdeckungs- und Fehlertests
Diese Tests prüfen keine Rechnung. Sie prüfen, dass der Code die Regeln der Spezifikation einhält. Sie lesen
Quelltexte oder generierte Listen und vergleichen sie mit der Erwartung. Das ist grob, aber billig und
zuverlässig, und es ersetzt Review-Aufmerksamkeit, die ein kleines Team nicht hat.

```mermaid
%% caption: Was welcher Architekturtest bewacht. Jeder Test sichert eine Aussage der Spezifikation ab.
flowchart TB
  A["architecture_test Kern"] --> A1["kein Flutter, kein dart:io, keine App im Kern"]
  A --> A2["kein Tool importiert ein anderes Tool"]
  A --> A3["definition.dart bleibt logikfrei"]
  B["architecture_test Server"] --> B1["Server ohne Flutter und ohne App"]
  C["architecture_app_test"] --> C1["Tool-Seite baut keine Feld-Widgets selbst"]
  D["registry_coverage_test"] --> D1["Generator vergisst kein Tool, keinen Beitrag, keinen Text"]
  E["members_consistency_test"] --> E1["Daten und Funktionen einer Familie gleich"]
```

### 5.1 Importregeln
`packages/gcw_core/test/architecture_test.dart` hat drei Tests. Der erste liest jede Dart-Datei unter `lib/` des Kerns
und verlangt, dass sie weder `package:flutter`, `package:material_ui`, `dart:ui`, `package:gcw_app`,
`package:gcw_server` noch `dart:io` importiert ([ARCH-001, ARCH-002](../../spec/18-architekturqualitaet.md)). Das
ist die **Abhängigkeitsregel** der Clean Architecture als Test ([Kapitel 30](10-architektur.md)): Der Kern kennt weder
Oberfläche noch Server, darum läuft er im Server und in Tests ohne Flutter. Vor der Prüfung entfernt die Funktion
`stripComments` die Kommentare, damit ein im Kommentar erwähnter Import nicht als Verstoß zählt.

Der zweite Test verbietet, dass ein Tool ein anderes Tool importiert. Gemeinsamer Code gehört nach `_common`. Der
dritte hält `definition.dart` logikfrei: Die Datei darf nur `dart:`, `src/tool.dart`, `src/fields.dart`,
`members_data.dart` und die generierten Daten-Register importieren ([TOOL-002](../../spec/02-tool.md)). Der Grund: Die
App lädt beim Start alle Definitionen, aber nur ein Tool-Modul beim Öffnen, und das geht nur, wenn die Definition keine
Logik mitzieht.

`packages/gcw_server/test/architecture_test.dart` prüft dasselbe für den Server ([ARCH-003](../../spec/18-architekturqualitaet.md),
[BUILD-006](../../spec/09-build-server.md)). `packages/gcw_app/test/architecture_app_test.dart` wacht über ein
Detail der App: `tool_page.dart` darf `GcwCoordinateField` und `GcwMultiSelectField` nicht kennen, weil die Seite die
Feld-Widgets sonst selbst auswählen würde statt über `buildField` ([Kapitel 21](55-ui.md)). Das Muster ist immer
dasselbe: eine Regel, ein Test, der den Quelltext liest.

```dart
// richtig: Tool-Seite ruft nur buildField, kennt keine Feld-Widgets
// (architecture_app_test.dart prüft: kein 'GcwCoordinateField' in tool_page.dart)
final widget = buildField(FieldRenderContext(field: f, form: form, locale: locale));

// falsch: die Tool-Seite wählt selbst nach Feldart
if (f.kind is CoordinateFieldKind) { return GcwCoordinateField(/* ... */); }
```

### 5.2 Abdeckung: Der Generator darf nichts vergessen
`registry_coverage_test.dart` belegt T1 und T2 ([Kapitel 33](15-generator.md)). Er vergleicht die Dateien auf der Platte
mit der generierten API:

1. Jeder Tool-Ordner mit `run.dart` steckt in `toolEntries` und in `toolDefinitions` (gleiche IDs, gleiche
   Reihenfolge, IDs eindeutig).
2. Jede Beitragsdatei `contrib/<punkt>.dart` (Koordinatenformate, Einheiten, Konstanten, Alphabete) steht in der
   passenden generierten Register-Datei.
3. Jede englische Textquelle (`l10n/en.arb`, `common_en.arb`) steht im Katalog `englishTexts`.
4. Jeder Textschlüssel, den Definitionen und Beiträge nennen (Titel, Gruppen, Feldlabels, Optionen, Mitglieder,
   Einheiten, Konstanten, Alphabete, Formate), hat einen Text.
5. Jede Übersetzungsdatei `app_<locale>.arb` steht in `supportedLocales`, und ihre Einträge stehen im geladenen Katalog.

Fehlt etwas, nennt die Meldung die Abhilfe (`Generator ausführen: dart run tool/gen.dart`). Dadurch wird ein
vergessener Generatorlauf oder ein fehlender Text im Build sichtbar, nicht erst bei der Nutzerin. Das Prüfen, ob die
generierten Dateien aktuell sind, übernimmt zusätzlich der Generator selbst mit `dart run tool/gen.dart --check`
(siehe [Kapitel 63](90-build-pipeline.md)).

### 5.3 Fehlertests
Fehler testest du auf drei Ebenen. In der **Logik** prüfst du den `code` und die `fields` der `AppException` mit
`runErr` (Abschnitt 3.1). An der **Feldprüfung** prüfst du jede Feldart in der Tabelle von `fields_test.dart`, zum
Beispiel `error_field_range` für einen Wert unter dem Minimum. Und im **Rahmen** prüft `app_test.dart` den globalen
Fang: Der Test ruft `showErrorDialog()` zweimal auf, erwartet genau **eine** Snackbar und noch keinen Dialog, tippt auf
„Details“ und erwartet genau **einen** Dialog mit der Schaltfläche „Send report“. Danach baut er `errorPlaceholder(...)` und erwartet den ruhigen Hinweis „This part of the
screen could not be drawn.“ statt des grauen Bildschirms ([Q1](../../anforderungen.md), [Kapitel 42](40-fehler.md)).
Der Test ruft die Bausteine direkt auf und ersetzt nicht die globalen Hooks des Test-Rahmens, weil
`FlutterError.onError` im Test vom Test-Rahmen selbst benutzt wird.

Der Server hat seine Fehlertests in `api_test.dart`: kaputtes JSON ergibt 400 `invalid_json`, ein falscher Feldtyp
422, ein unbekanntes Feld 422 `error_field_unknown`, ein unbekanntes Tool 404, ein langes Tool ohne Job-Endpunkt 409
([Kapitel 61](65-server.md)). Hier steht der Fehlercode im JSON-Feld `code`, genau wie im Logiktest.

### 5.4 Die Architekturtests ARCH-017 bis ARCH-035
> **Änderung (Review R6, Schritt 6):** Die drei Tests aus 5.1 sind jetzt Teil eines Inventars. Die ausführliche Erklärung (Gruppen, Scanner `arch_scan.dart`, Selbsttests, `archExceptions`) steht in [Kapitel 16, Abschnitt 5a](16-architektur-qualitaet.md); hier nur das Wichtigste für den Testalltag.

- **Wo:** `gcw_core/test/architecture_rules_test.dart` (alle drei Pakete), `gcw_core/test/support/arch_scan.dart`, `gcw_server/test/architecture_test.dart` (ARCH-030), `gcw_app/test/architecture_app_test.dart`.
- **Jede Regel hat einen Selbsttest** ([ARCH-032](../../spec/18-architekturqualitaet.md)): ein absichtlich schlechter Beispielstring muss eine Meldung ergeben.
- **Ausnahmen** nur in `archExceptions`, mit Regel, Datei, Datum und Grund; ein überflüssiger Eintrag bricht den Test ([ARCH-031](../../spec/18-architekturqualitaet.md)).
- **Wenn ein Architekturtest rot wird:** erst die Meldung lesen (Regel-ID und Datei stehen drin), dann die Regel in [`spec/18`](../../spec/18-architekturqualitaet.md) §6 nachschlagen. Nicht die Regel abschwächen, sondern den Code ändern oder eine begründete Ausnahme eintragen.

### 5.5 Lauf-, Datei- und Server-Tests (Überblick)
| Was | Datei | Besonderheit |
|---|---|---|
| `RunController`, `ToolSession`, Zeitlimit, `checkpoint()`, Teilergebnis | `gcw_core/test/run_controller_test.dart`, `tool_session_test.dart`, `run_timeout_test.dart`, `run_checkpoint_test.dart`, `run_partial_test.dart`, `should_switch_test.dart` | `fake_async`, keine echte Wartezeit ([TEST-031](../../spec/08-tests.md)) |
| `GcwRunArea` im Widget-Test | Fake: `gcw_app/test/support/fake_run_controller.dart`; die Übergabe nennt `run_area_test.dart`, diese Datei liegt aber **nicht** in `gcw_app/test/` (nur eine fremde Datei gleichen Namens im Projekt-Root, Übergabe 6b-C Nr. 4) | der Test sagt `emit`/`becomeVisible`, keine Isolates ([TEST-032](../../spec/08-tests.md)) |
| Dateien, Bilder, Base64 | `gcw_core/test/files_test.dart`, `gcw_server/test/files_api_test.dart`, `gcw_app/test/files_app_test.dart` mit `FakeFilePicker` | kein Dateidialog im Test ([TEST-041](../../spec/08-tests.md), [Kapitel 26](26-dateien-bilder-teilergebnisse.md)) |
| Server-Isolate | `gcw_server/test/isolate_test.dart`, `jobs_timeout_test.dart` | Endlos-Tool nur in einer Testliste (`hangCatalog`), [Kapitel 66](66-server-laeufe-beenden.md) |
| Ausgabe `copy` exakt | `gcw_core/test/output_copy_property_test.dart` | Property-Test je Ausgabeart ([TEST-037](../../spec/08-tests.md)) |

## 6. Anleitung: ein UI-Test für ein Tool (Szenario 12)
Angenommen, du hast ein neues Tool angelegt ([Kapitel 50](20-neues-tool.md)). So testest du es. Du fasst dabei nur
Dateien unter `packages/gcw_core/test/` und `packages/gcw_app/test/` an, keine Produktionsdatei.

**Schritt 1: Prüfe, dass der generische Test dein Tool kennt.** Lasse den Generator laufen
(`dart run tool/gen.dart` im Ordner `packages/gcw_core`) und starte `flutter test packages/gcw_app --plain-name "mein_tool"`
(die ID ist der Testname). Wird der Test grün, rendert jedes deiner Felder. Mehr braucht ein einfaches Tool für den
Smoke-Test nicht ([TEST-006](../../spec/08-tests.md)).

**Schritt 2: Schreibe den Logiktest.** Lege eine Datei `packages/gcw_core/test/mein_tool_test.dart` an. Nutze
`runOk` und `runErr` und eine Falltabelle als Record:

```dart
// packages/gcw_core/test/mein_tool_test.dart (Vorlage nach rot13_test.dart und family_coords_test.dart)
import 'package:gcw_core/gcw_core.dart';
import 'package:test/test.dart';
import 'support/run_tool.dart';

typedef Case = ({String name, num a, num b, num expected});

void main() {
  final cases = <Case>[
    (name: '6 / 3 -> 2', a: 6, b: 3, expected: 2),
    (name: '1 / 4 -> 0.25', a: 1, b: 4, expected: 0.25),
  ];
  for (final c in cases) {
    test(c.name, () async {
      final output = await runOk('divide', {'numerator': c.a, 'denominator': c.b});
      expect((output as NumberOutput).value, c.expected);
    });
  }
  test('Nenner 0 -> error_divide_by_zero am Feld denominator', () async {
    final error = await runErr('divide', {'numerator': 1, 'denominator': 0});
    expect(error.code, 'error_divide_by_zero');
    expect(error.fields['field'], 'denominator');
  });
}
```

Setze für `divide` die ID deines Tools ein. Die Falltabelle zeigt das Muster; die Zahlen sind ein Beispiel für das
vorhandene Divisions-Tool.

**Schritt 3: Schreibe den fachlichen UI-Test.** Ergänze in `packages/gcw_app/test/field_renderer_test.dart` im
Block `fachliche UI-Tests` einen `testWidgets`-Aufruf. Das ist der echte Test des Divisions-Tools, den du als
Vorlage nutzt:

```dart
// packages/gcw_app/test/field_renderer_test.dart
testWidgets('Division: Fehler markiert das Feld (ERR-006)', (tester) async {
  await pumpTool(tester, 'divide');
  await enter(tester, 'numerator', '1');
  await enter(tester, 'denominator', '0');
  await run(tester);
  // Einmal im Ergebnisbereich, einmal als Fehlertext am Feld „Nenner“.
  expect(find.text('Division by zero is not allowed.'), findsNWidgets(2));
});
```

Der erwartete Text steht in der `en.arb` deines Tool-Ordners (`"error_divide_by_zero": "Division by zero is not
allowed."`, [Kapitel 44](50-i18n.md)). Weil UI-Tests auf Englisch laufen, ändert eine Übersetzung den Test nie.

**Schritt 4: Starte nur deinen Test.** Mit `--plain-name` wählst du Tests nach dem Namen aus:
`flutter test packages/gcw_app/test/field_renderer_test.dart --plain-name "Division"`. Erst wenn er grün ist, lässt du
den ganzen Lauf laufen.

**Schritt 5: Prüfe die Liste der angefassten Dateien.** Es sind höchstens `packages/gcw_core/test/mein_tool_test.dart`
und `packages/gcw_app/test/field_renderer_test.dart` (oder eine neue Datei neben ihr). In `lib/` ändert sich nichts
([CHK-028](../../spec/12-checklisten.md)).

> Hinweis zur Ablage: [TEST-013](../../spec/08-tests.md) sieht Tests je Tool unter `test/tools/<kategorie>/<tool>/`
> vor. Der Prototyp legt sie flach in `test/` ab (wenige Tools, ein generischer Test je Tool). Das ist laut TEST-013 für den Prototyp so vorgesehen, im Zielrepository gilt die Ordnerstruktur (Abschnitt 8).

## 7. Befehle
Alle Befehle laufen im Ordner `refactoring/arc/prototype`, wenn nichts anderes dasteht. Sie stammen aus
[`HOWTO.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/HOWTO.md) und `.woodpecker.yml` im Prototyp.

| Zweck | Befehl |
|---|---|
| Einmal einrichten | `./tool/setup.ps1` (Pakete holen und Generator laufen lassen, [Kapitel 63](90-build-pipeline.md)) |
| Kern-Tests | `dart test packages/gcw_core` |
| Server-Tests | `dart test packages/gcw_server` |
| App-Tests | `flutter test packages/gcw_app` |
| App-Tests wie die Pipeline | `flutter test packages/gcw_app --exclude-tags golden,isolate` |
| Eine Datei | `dart test packages/gcw_core/test/rot13_test.dart` |
| Ein Fall nach Name | `dart test packages/gcw_core/test/rot13_test.dart --plain-name "decode: nop"` |
| Analyse | `flutter analyze` |
| Format prüfen | siehe die Pfadliste in `.woodpecker.yml`, [Kapitel 63](90-build-pipeline.md) |

Vor jedem Merge müssen Format, Analyse und Tests grün sein ([TEST-015](../../spec/08-tests.md),
[CHK-024](../../spec/12-checklisten.md)). Ein Test darf nicht ohne Verweis auf ein Issue deaktiviert werden
([TEST-014](../../spec/08-tests.md)).

## 8. Was der Prototyp heute (noch) nicht zeigt
Die Spezifikation ist an einigen Stellen strenger oder genauer als der Prototyp. Dieses Handbuch beschreibt den Stand
des Prototyps, und bei Widerspruch gilt die Spezifikation. Die Abweichungen sind hier offen genannt, damit niemand
nach Dateien sucht, die es nicht gibt.

| Regel | Spezifikation | Prototyp |
|---|---|---|
| [TEST-002, TEST-008, TEST-017](../../spec/08-tests.md) | Jedes Tool hat `examples`; ein Smoke-Test öffnet jedes Tool mit Beispieleingabe und prüft Ergebnis. | Der generische Test öffnet jedes Tool und prüft die Felder, aber nicht über `examples` und nicht das Ergebnis. Das Ergebnis prüfen die fachlichen Tests je Tool. |
| [TEST-004](../../spec/08-tests.md) | Contract-Test: dieselbe Eingabe gegen Kern, UI und REST. | Kern, UI und REST haben getrennte Tests; kein gemeinsamer Contract-Test. |
| [TEST-009](../../spec/08-tests.md) | Standardlauf in der Breite 360 dp (compact), Textskala 1.0; `pumpTool` nutzt 360 × 1400, damit Tool-Seiten ohne Scrollen bedienbar sind; volle Matrix (2 Größen × 1.0/3.0) nur in der CI. | Stand von `test/support/pump.dart`: `pumpTool` 500 × 1400, `pumpApp` 500 × 1500 (einzelne Tests 1200 für die Seitenleiste); keine Matrix. Die 360 aus TEST-009 sind dort noch nicht umgesetzt (so im Code gelesen, nicht ausgeführt). |
| [TEST-012, TEST-023](../../spec/08-tests.md) | Golden-Tests für `ui_kit`-Bausteine. | Keine Goldens; die Pipeline schließt das Tag `golden` aber schon aus. |
| [TEST-013](../../spec/08-tests.md) | Tests unter `test/tools/<kategorie>/<tool>/`. | Flach in `test/`. |
| [TEST-031 bis TEST-036](../../spec/08-tests.md) | Lauf-Tests: `RunController` mit `fake_async`, `FakeRunController` im Widget-Test, Server `200`/`202`, kooperativer Abbruch im Web. | Vorhanden (Abschnitt 5.5), **nicht gelaufen**: TEST-036 (kein passender Browser, Übergabe 4c). Der frühere `FakeJobRunner` entfällt. |
| [TEST-015](../../spec/08-tests.md) | `dart format -l 120`. | Die Pipeline ruft `dart format --set-exit-if-changed` ohne `-l 120`. |

Außerdem nennt [ADR-0009](../../adr/ADR-0009-teststrategie.md) die Signatur `pumpTool(tester, toolId, start: {...})`.
Die Spezifikation ([TEST-005](../../spec/08-tests.md)) und der Code verwenden `values:`; das ADR ist hier veraltet.

## 9. Bestandstests migrieren (Beispiel Formelrechner)
Der Bestand hat 874 `test(`-Aufrufe in 348 Dart-Testdateien ([`bestand.md`](../../bestand.md)). Sie sind das Sicherheitsnetz
der Migration ([Kapitel 71](85-migration.md)): Solange die alten Tests auf dem neuen Code grün sind, ist das
Verhalten erhalten. Die Regel dazu ist bewusst bescheiden ([TEST-026](../../spec/08-tests.md)): Es gibt **keinen
Massenumbau**. Nur wer einen Test ohnehin inhaltlich ändert, stellt seine Tabelle auf Records um.

Der Formelrechner ist der wichtigste Einzelfall ([U7](../../anforderungen.md), [ADR-0016](../../adr/ADR-0016-formelrechner.md)).
Parser (`formula_parser.dart`, 29 KB) und Painter (`formula_painter.dart`, 30 KB) haben unter
`test/tools/formula_solver/logic/` brauchbare Tests. Das Vorgehen in vier Schritten:

1. **Tests unverändert mitnehmen.** Kopiere die Testdateien neben den migrierten Parser und führe sie aus. Sie
   zeigen sofort, welche Imports und Signaturen sich geändert haben.
2. **Auf `package:test` umstellen.** Die Logik-Tests des neuen Parsers laufen im Kern und dürfen kein Flutter
   importieren ([TEST-003](../../spec/08-tests.md)). Aus `import 'package:flutter_test/flutter_test.dart'` wird
   `import 'package:test/test.dart'`. Aufrufe wie `i18n(context, ...)` sind in der Logik nicht erlaubt; Texte kommen
   über Schlüssel ([Kapitel 44](50-i18n.md)).
3. **An die neuen Schnittstellen anpassen.** Parser und Evaluator sind reines Dart, der Renderer gehört in das
   `ui_kit` ([COMP-013](../../spec/11-spezialkomponenten.md)). Die Tests rufen die neue Schnittstelle auf, die
   Eingaben und Erwartungen bleiben gleich.
4. **Korpus als Sicherheitsnetz.** Alte gespeicherte Formeln müssen weiter parsen
   ([COMP-014](../../spec/11-spezialkomponenten.md)). Lege die Bestandsformeln als Datei `*_cases.dart` ab
   ([TEST-030](../../spec/08-tests.md)) und erzeuge daraus je Formel einen Test ([TEST-027](../../spec/08-tests.md)).

Das Muster für die Umstellung einer Tabelle zeigt der folgende Vorher-Nachher-Vergleich. „Vorher“ ist das
Muster, das im Bestand verbreitet ist (`List<Map<String, Object?>>`, nach [`bestand.md`](../../bestand.md) Abschnitt 5);
der Code ist eine Illustration. „Nachher“ ist der Stil von `rot13_test.dart`:

```dart
// vorher (Muster aus dem Bestand, Illustration)
final cases = <Map<String, Object?>>[
  {'input': 'A+B', 'expected': '23'},
];
for (final c in cases) {
  test(c['input'] as String, () => expect(evaluate(c['input'] as String), c['expected']));
}

// nachher (Stil des Prototyps)
typedef FormulaCase = ({String name, String input, String expected});
final cases = <FormulaCase>[
  (name: 'A+B -> 23', input: 'A+B', expected: '23'),
];
for (final c in cases) {
  test(c.name, () => expect(evaluate(c.input), c.expected));
}
```

(`evaluate` steht hier für die Funktion des Formelrechners; die Namen sind kein Prototyp-Code, weil der Prototyp
keinen Formelrechner enthält, siehe [Kapitel 23](80-spezial.md).)

## 10. Häufige Fehler
| Fehler | Richtig |
|---|---|
| Ein Test vergleicht den übersetzten Fehlertext. | Im Logiktest `error.code` prüfen, im UI-Test den englischen Text ([TEST-007](../../spec/08-tests.md)). |
| Ein `test` enthält eine `for`-Schleife über alle Fälle. | Die Schleife steht außen und registriert pro Fall einen Test ([TEST-027](../../spec/08-tests.md)). |
| Ein UI-Test baut ein eigenes `MaterialApp`. | `pumpTool` oder `pumpApp` nutzen ([TEST-005](../../spec/08-tests.md)). |
| Der Logiktest ruft `MyTool().run(model)` direkt auf. | `runOk`/`runErr` nutzen, damit die Feldprüfung mitläuft. |
| Ein Test erzeugt `DateTime.now()` oder `Random()`. | Uhr und IDs aus `inMemoryServices` verwenden ([ARCH-013](../../spec/18-architekturqualitaet.md)). |
| Nach dem Tippen fehlt `pumpAndSettle`, der Test sieht den alten Zustand. | `run(tester)` oder `await tester.pumpAndSettle()` aufrufen. |
| Ein Test wird auskommentiert, damit die Pipeline grün wird. | Ein Issue anlegen und den Test mit dessen Nummer markieren ([TEST-014](../../spec/08-tests.md)). |

## 11. Verweise
Fehler und ihre Anzeige: [Kapitel 42](40-fehler.md). Jobs und ihre Tests: [Kapitel 43](45-jobs.md). Server und
Contract: [Kapitel 61](65-server.md). Pipeline: [Kapitel 63](90-build-pipeline.md). Das UI-Handbuch erklärt das
Testen der Oberfläche aus Sicht der UI-Spezifikation: [UI-Handbuch: Testen](ui/70-testen.html). Anforderungen:
[Q2](../../anforderungen.md), [Q3](../../anforderungen.md).
