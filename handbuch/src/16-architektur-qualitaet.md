# 16 · Architekturanalyse: Clean Architecture und SOLID am Prototyp
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: alle (AGENTS 5.8), T1, T2, T4, P2, Q3, Q4
Verbindlich: [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-001 bis ARCH-035), [`spec/01-architektur.md`](../../spec/01-architektur.md) (ARC-001 bis ARC-031), [ADR-0002](../../adr/ADR-0002-schichten-pakete.md), [ADR-0003](../../adr/ADR-0003-tool-modell.md), [ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md), [ADR-0028](../../adr/ADR-0028-metadaten-runner.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md), [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md)

Dieses Kapitel prüft die Architektur gegen ihre eigenen Leitplanken: **Clean Architecture** und die fünf
**SOLID**-Prinzipien. Es sagt nicht nur, dass der Prototyp sie einhält, sondern zeigt für jedes Prinzip,
**wo** im Code der Beleg steht, wie ein **Verstoß** aussähe und **wo der Prototyp selbst abweicht**. Die
Leitplanken sind ausdrücklich „Leitplanke, kein Dogma“ (AGENTS 5.8): Maßstab sind Testbarkeit,
Austauschbarkeit und eine niedrige Einstiegshürde, nicht Zeremonie. Danach kannst du bei einem
Pull-Request begründen, ob eine Änderung zur Architektur passt, du kannst die Änderungsauswirkung
(„was muss ich anfassen?“) abschätzen und kennst die Stellen, die man vereinfachen könnte. Die Bausteine
selbst erklären [Kapitel 10](10-architektur.md) (Pakete und Ports), [Kapitel 12](12-tool-modell.md)
(Tool-Modell), [Kapitel 13](13-feldmodell.md) (Felder) und [Kapitel 15](15-generator.md) (Generator).
Unbekannte Dart-Begriffe stehen in der [Referenz](96-dart-flutter-referenz.md).

## 1. Clean Architecture: die Ringe

*Clean Architecture* stellt sich das Programm als Ringe vor. Innen liegt, was sich selten ändert und am
wichtigsten ist (fachliche Regeln). Außen liegt, was sich oft ändert oder austauschbar sein soll
(Oberfläche, Speicher, Plugins). Die einzige Regel heißt **Abhängigkeitsregel**: Code darf nur nach innen
zeigen. Ein innerer Ring weiß nichts von einem äußeren.

```mermaid
%% caption: Die Ringe von Clean Architecture auf die Orte im Prototyp abgebildet. Pfeile zeigen nach innen.
flowchart TB
  FW["Frameworks: Flutter, material_ui, shared_preferences, dart:io"]
  AD["Adapter und Darstellung: gcw_app/lib/src, gcw_server/lib"]
  PORT["Ports: KeyValueStore, AssetSource"]
  APPL["Anwendungsfall: ToolEntry.runValues, validateValues, RunEvent"]
  DOM["Domäne: Tool-Ordner, Modelle, FieldSpec, Result, AppException"]
  FW --> AD
  AD --> PORT
  AD --> APPL
  APPL --> DOM
  PORT --> DOM
```

Die Zuordnung zu Paketen und Dateien steht in [Kapitel 10](10-architektur.md), Abschnitt 3. Hier der Beleg,
dass die Richtung **gilt**, nicht nur gezeichnet ist:

| Behauptung | Beleg (Datei) | Wer prüft es? |
|---|---|---|
| Der Kern importiert nichts Äußeres | [`gcw_core/pubspec.yaml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/pubspec.yaml): keine Laufzeit-Abhängigkeit, nur `test` zum Entwickeln | Compiler, [`architecture_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/architecture_test.dart) ([ARCH-001](../../spec/18-architekturqualitaet.md), [ARCH-002](../../spec/18-architekturqualitaet.md)) |
| Der Server kennt weder App noch Flutter | [`gcw_server/pubspec.yaml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/pubspec.yaml): nur `gcw_core` | [`gcw_server/test/architecture_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_server/test/architecture_test.dart) ([ARCH-003](../../spec/18-architekturqualitaet.md)) |
| Ein Tool kennt kein anderes Tool | Importe bleiben im eigenen Ordner oder in `_common` | `architecture_test.dart` ([ARC-008](../../spec/01-architektur.md)) |
| Eine Definition enthält keine Logik | nur Importe von `src/tool.dart`, `src/fields.dart`, `members_data.dart`, `*_registry.g.dart` | `architecture_test.dart` ([TOOL-023](../../spec/02-tool.md)) |
| Die Tool-Seite kennt keine Feld-Widgets | `tool_page.dart` enthält weder `GcwCoordinateField` noch `GcwMultiSelectField` | [`architecture_app_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/architecture_app_test.dart) |

### 1.1 Was bewusst fehlt: kein Use-Case- und Repository-Dreiklang

Das Lehrbuch verlangt oft für jede Berechnung eine Klasse `DivideUseCase`, ein Interface
`DivideRepository`, einen Mapper und ein Datenobjekt. Bei rund 800 Tools wären das über 3000 zusätzliche
Dateien. AGENTS 5.8 sagt dazu: „Eine reine Funktion bleibt eine Funktion.“ Der Prototyp folgt dem:

```dart
// packages/gcw_core/lib/tools/math/divide/run.dart (Auszug)
@override
Result<ToolOutput> run(DivideModel model, RunContext ctx) {
  if (model.denominator == 0) {
    return const Err(
      AppException('error_divide_by_zero', fields: {'field': 'denominator'}),
    );
  }
  return Ok(NumberOutput(model.numerator / model.denominator));
}
```

Das ist die ganze Fachlogik der Division. Der „Anwendungsfall“ ist **eine** gemeinsame Methode für alle
Tools, `ToolEntry.runValues`. Domäne und Anwendungsschicht liegen im selben Paket. Der Preis: Die
Schichtgrenze zwischen beiden ist nur eine Dateigrenze (`tool.dart`, `fields.dart`), nicht eine
Paketgrenze. Der Nutzen: Ein neues Tool kostet drei kleine Dateien statt zehn
([ADR-0002](../../adr/ADR-0002-schichten-pakete.md), Option 3).

## 2. SOLID Prinzip für Prinzip

SOLID sind fünf Entwurfsregeln, deren Anfangsbuchstaben das Wort bilden. Zu jeder gibt es hier vier
Dinge: eine kurze Erklärung, den **Beleg** im Code, ein **Gegenbeispiel** (was ein Verstoß wäre) und die
**Grenze** des Prototyps.

### S: Single Responsibility (eine Verantwortung)

**Erklärt:** Eine Klasse oder Datei hat genau einen Grund, sich zu ändern. Ändert sich das Aussehen eines
Feldes, soll das nicht die Berechnung von Jobs berühren. Die Spezifikation verlangt, dass eine Tool-Seite
„nur zusammensetzt“ ([ARCH-008](../../spec/18-architekturqualitaet.md)).

**Beleg:** Die Tool-Seite
[`tool_page.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_page.dart) (346 Zeilen) macht keine Feldprüfung,
keine Feld-Widgets und keine Job-Steuerung selbst. Sie setzt drei Bausteine zusammen, wie der Kopfkommentar
in einer Tabelle erklärt:

| Verantwortung | Baustein | Datei |
|---|---|---|
| Eingabewerte, Startwerte, Snapshot für Tab und Verlauf | `ToolForm` | [`tool_form.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tool_form.dart) |
| ein Widget je Feldart | `buildField` | [`fields/field_renderer.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/fields/field_renderer.dart) |
| Lauf, Zustand, „neuester Lauf gewinnt“, Abbruch (im Kern, flutterfrei) | `RunController`, `ToolSession` | [`run_contract.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/src/run_contract.dart) |
| Lauf anzeigen (Fortschritt, Abbrechen, Berechnen-Knopf) | `GcwRunArea` | [`run_area.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/run_area.dart) |
| Ergebnis anzeigen | `GcwResultView` | [`result_view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/result_view.dart) |

```mermaid
%% caption: SRP an der Tool-Seite. ToolPage setzt zusammen, jeder Baustein hat eine Aufgabe und ist einzeln testbar.
flowchart TB
  TP["ToolPage: zusammensetzen"]
  TF["ToolForm: Werte und Startwerte"]
  BF["buildField: ein Widget je Feldart"]
  JC["ToolSession und RunController: Lauf und Abbruch"]
  RV["GcwResultView: Ergebnis zeigen"]
  TP --> TF
  TP --> BF
  TP --> JC
  TP --> RV
```

Das Ergebnis ist testbar: `ToolForm` hat einen eigenen Test ohne Widget
([`tool_form_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/tool_form_test.dart), nur `test(...)`).
`RunController` und `ToolSession` liegen sogar im flutterfreien Kern und sind ohne Widget und mit `fake_async` prüfbar
(`run_controller_test.dart`, `tool_session_test.dart`, [TEST-031](../../spec/08-tests.md); Kapitel [45](45-jobs.md)). Auf Kern-Seite trennt der Aufbau eines Tool-Ordners Daten
(`definition.dart`), Modell (`model.dart`), Verhalten (`run.dart`) und Fachfunktion (`codec.dart`, `logic/`)
([TOOL-001](../../spec/02-tool.md)).

**Gegenbeispiel** (konstruiert): eine Seite, die alles selbst macht.

```dart
// FALSCH: eine Klasse prüft, rechnet, speichert und zeichnet
class Rot13Page extends StatefulWidget { /* … */ }
class _State extends State<Rot13Page> {
  void _run() {
    if (_controller.text.isEmpty) { setState(() => _error = 'leer'); return; } // Prüfung
    final result = rotate13(_controller.text);                                   // Fachlogik
    SharedPreferences.getInstance().then((p) => p.setString('last', result));   // Speicher
    setState(() => _result = result);                                            // Darstellung
  }
}
```

Eine solche Klasse ist nur über einen Widget-Test erreichbar, und jede Änderung an Speicherformat, Prüfung
oder Aussehen betrifft dieselbe Datei.

**Grenze im Prototyp:** [`tab_host.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tab_host.dart) hat 529 Zeilen. Der
`_TabHostState` allein umfasst rund 310 Zeilen (Zeilen 52 bis 363) und verbindet Zielwahl, Seitenleiste
und Tabs, Deeplink-Verarbeitung und Seitenwechsel. Das ist die größte Datei der App und der erste
Kandidat, wenn weitere Rahmenfunktionen dazukommen (Abschnitt 5).

### O: Open/Closed (offen für Erweiterung, geschlossen für Änderung)

**Erklärt:** Neues Verhalten kommt durch **Hinzufügen** hinzu, nicht durch Ändern zentraler Stellen. Das
ist das Herz von [T1](../../anforderungen.md) bis [T4](../../anforderungen.md): neues Tool, neue Folge,
neues Format = ein Eintrag ([ARCH-009](../../spec/18-architekturqualitaet.md)).

**Beleg:** Es gibt keine Liste, die man ändern muss. Drei Mechanismen tragen es:

| Erweiterung | Was du hinzufügst | Was automatisch passiert |
|---|---|---|
| neues Tool | Ordner mit `definition.dart`, `run.dart`, `l10n/en.arb` | Generator nimmt es in `toolDefinitions`, `loadTool`, `toolEntries` und die Texte auf ([Kapitel 15](15-generator.md)) |
| neue Zahlenfolge | eine Zeile in `members_data.dart`, eine Funktion in `members.dart` | „n-te Zahl“ und „Vorkommen suchen“ gelten sofort, weil sie einmal im Familienvertrag stehen (`findInSequence`) |
| neues Koordinatenformat | ein Eintrag in `contrib/coordinate_formats.dart` | Auswahl, Teilfelder, Prüfung und OpenAPI lesen die Liste `coordinateFormats` |
| neue Einheit, Konstante, Alphabet | ein Eintrag in `contrib/…` | `UnitFieldKind`, `AlphabetFieldKind` und die Server-Schemas lesen die generierte Liste |

```mermaid
%% caption: OCP am Beispiel Koordinatenformat. Nur die Beitragsdatei ändert sich, alle Verbraucher lesen die erzeugte Liste.
flowchart TB
  C["tools/coords/.../contrib/coordinate_formats.dart: ein neuer Eintrag"]
  G["tool/gen.dart"]
  L["coordinateFormats in format_registry.g.dart"]
  V["validateValues: Format prüfen"]
  W["GcwCoordinateField: Teilfelder zeichnen"]
  S["openapi.dart: Schema"]
  C --> G --> L
  L --> V
  L --> W
  L --> S
```

Auch im Code des Verbrauchers steht keine Fallunterscheidung über Formate. `GcwCoordinateField` liest
`coordinateFormatByKey(form.format)` und rendert die Teilfelder (`parts`) des Eintrags. Ein `switch` über
Formatnamen gibt es nicht ([EXT-005](../../spec/17-erweiterungen.md), [EXT-013](../../spec/17-erweiterungen.md)).

**Gegenbeispiel** (konstruiert, so verbietet es [EXT-030](../../spec/17-erweiterungen.md)):

```dart
// FALSCH: jede Erweiterung ändert diese Funktion
Widget coordinateInput(String format) {
  switch (format) {
    case 'coords_dmm': return DmmInput();
    case 'coords_dms': return DmsInput();
    // neues Format => hier ein weiterer case, plus neue Widget-Klasse
  }
}
```

Im Bestand ist das der Normalfall: `registry.dart` importiert 584 Dateien aus `tools/` und ist zugleich die
einzige Liste ([`bestand.md`](../../bestand.md)).

**Grenze im Prototyp:** OCP gilt für **Einträge**, bewusst nicht für **Arten**. Eine neue Feldart, eine
neue `ToolOutput`-Variante oder eine neue `ToolBody`-Variante ändert Kern, App und Server gleichzeitig.
Das ist gewollt: Der Compiler soll jede Stelle zeigen ([ARCH-014](../../spec/18-architekturqualitaet.md),
[Kapitel 13](13-feldmodell.md), Abschnitt 11). Es bleibt eine Lücke, die der Compiler **nicht**
schließt: Das Schema der Ausgaben in `openapi.dart` ist eine handgeschriebene Liste (`oneOf` mit den
Fällen `text` und `number`), kein `switch` über `ToolOutput`. Eine dritte Ausgabeart würde dort nicht
auffallen, während `outputJson` in `json.dart` (ein `switch`) den Build bricht.

### L: Liskov Substitution (austauschbar bei gleichem Vertrag)

**Erklärt:** Wo ein Typ erwartet wird, muss jede Umsetzung stehen können, ohne dass der Aufrufer
Sonderfälle braucht. Wer einen `KeyValueStore` bekommt, darf sich nicht fragen müssen, welcher es ist
([ARCH-010](../../spec/18-architekturqualitaet.md)).

**Beleg:** Zwei Stellen.

*Erstens die Ports.* Jeder hat mindestens einen echten und einen Test-Adapter:

```mermaid
%% caption: Ports des Kerns mit ihren Adaptern. Jeder Adapter hält denselben Vertrag, der Aufrufer sieht nur die Schnittstelle.
classDiagram
  class KeyValueStore {
    <<interface>>
    +readString(key)
    +writeString(key, value)
    +keys()
  }
  class AssetSource {
    <<interface>>
    +loadString(path)
  }
  class PrefsKeyValueStore
  class InMemoryKeyValueStore
  class RootBundleAssetSource
  class FileAssetSource
  class InMemoryAssetSource
  KeyValueStore <|.. PrefsKeyValueStore
  KeyValueStore <|.. InMemoryKeyValueStore
  AssetSource <|.. RootBundleAssetSource
  AssetSource <|.. FileAssetSource
  AssetSource <|.. InMemoryAssetSource
```

*Zweitens die Tool-Arten.* `ToolEntry.runValues` behandelt jedes `Tool<M>` gleich. `CalcTool` und `CodecTool`
sind die einzigen erlaubten Untertypen von `sealed class Tool<M>`, der `switch` hat keinen
`default`. Ein Tool, das den Vertrag bricht, kompiliert nicht ([Kapitel 12](12-tool-modell.md), Abschnitt 4.1).

**Gegenbeispiel:** Ein Adapter, der den Vertrag verändert.

```dart
// FALSCH: dieser Store verschluckt Fehler, während die anderen werfen
final class QuietStore implements KeyValueStore {
  @override
  Future<String?> readString(String key) async {
    try { return _read(key); } catch (_) { return ''; }  // '' ist kein null: die Stores darüber lesen es als Wert
  }
  // …
}
```

**Grenze im Prototyp:** Beim Port `AssetSource` ist der Vertrag **unscharf**: Die drei Adapter melden eine
fehlende Datei mit verschiedenen Ausnahmetypen. Der Flutter-Adapter wirft `FlutterError`, der
Dateisystem-Adapter `FileSystemException`, der Test-Adapter `StateError`. Das Tool `flag_lookup` gleicht das
aus, indem es bewusst `on Object` fängt und einen **einzigen** typisierten Fehler zurückgibt
(`error_symbol_asset`, siehe [Kapitel 10](10-architektur.md), Abschnitt 6.2). Sauberer wäre ein Vertrag, der
sagt, **welche** Ausnahme ein Adapter wirft. Die Spezifikation fordert dafür **Contract-Tests**
([ARCH-010](../../spec/18-architekturqualitaet.md)). Im Prototyp gibt es keinen. Die Adapter werden nur
indirekt getestet (`InMemory…` in vielen Tests, `FileAssetSource` über die Server-Tests).

### I: Interface Segregation (schmale Schnittstellen)

**Erklärt:** Eine Schnittstelle enthält nur, was ihre Nutzer brauchen. Eine „Gott-Schnittstelle“ mit
Dutzenden Methoden zwingt jeden Implementierer und Tester, alles zu kennen
([ARCH-011](../../spec/18-architekturqualitaet.md): typisch höchstens fünf Methoden).

**Beleg:**

| Schnittstelle | Umfang | Datei |
|---|---|---|
| `AssetSource` | 1 Methode (`loadString`) | `gcw_core/lib/src/assets.dart` |
| `RunContext` | 2 Felder (`pause`, `assets`), bewusst **ohne** Locale, UI, Isolate | `gcw_core/lib/src/job.dart` ([TOOL-026](../../spec/02-tool.md)) |
| `FieldRenderContext` | nur Feld, Formular, Sprache, Fehlercode | `field_renderer.dart` |
| `Tool<M>` und die drei Arten | je ein bis zwei Methoden | `gcw_core/lib/src/tool.dart` |

`RunContext` ist das beste Beispiel. Im Bestand ist `GCWTool` zugleich Seite und Rahmen und hält Widget,
Kennung und weitere Eigenschaften in einem Objekt ([`bestand.md`](../../bestand.md)). Im Neubau bekommt ein
Tool zur Laufzeit genau zwei Dinge: eine Pause-Funktion und eine Asset-Quelle.

**Gegenbeispiel:**

```dart
// FALSCH: ein Kontext mit allem, was irgendein Tool je gebraucht hat
final class RunContext {
  final BuildContext uiContext;     // macht den Kern flutterabhängig
  final String locale;
  final void Function(String) sink;
  final Duration timeout;
  final CancelToken cancel;
  // …
}
```

Genau diese Felder (`sink`, `cancel`, `timeout`, Locale) schließt [TOOL-026](../../spec/02-tool.md) aus.

**Grenze im Prototyp:** `KeyValueStore` hat **sechs** Methoden (`readString`, `writeString`,
`readStringList`, `writeStringList`, `remove`, `keys`) und liegt damit über der Faustregel von fünf. Er ist
trotzdem einheitlich: Lesen und Schreiben je für Text und Liste, dazu Löschen und Schlüsselliste. Eine Aufteilung
in zwei Schnittstellen würde zwei Adapter statt einem verlangen. Außerdem reicht die App an Widgets das ganze
Bündel `AppServices` (acht Dienste), obwohl `ToolPage` nur `newId`, `now`, `assets` und die Stores
braucht.

### D: Dependency Inversion (von Abstraktionen abhängen)

**Erklärt:** Die wichtige Logik hängt nicht vom Konkreten ab (Plugin, Uhr, Dateisystem), sondern von einer
Schnittstelle, die **sie selbst** vorgibt. Das Konkrete wird an **einer** Stelle eingesetzt, der
Composition Root ([ARCH-007](../../spec/18-architekturqualitaet.md), [ARCH-012](../../spec/18-architekturqualitaet.md)).

**Beleg:** Die Verdrahtung steht in
[`services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/services.dart) (`AppServices.standard()`) und für den
Server in `GcwApi` mit `ServerConfig`. Alle Dienste liegen mit **Schnittstellentypen** vor
(`KeyValueStore`, `AssetSource`, `Clock`, `IdGenerator`, `ToolLoader`). Nur `standard()` kennt
`PrefsKeyValueStore`. Zugriffe auf `shared_preferences` gibt es in **einer** Datei; `DateTime.now` und
`Random` kommen in Widgets nicht vor ([ARCH-013](../../spec/18-architekturqualitaet.md)).

```dart
// packages/gcw_app/lib/src/services.dart (Auszug)
typedef Clock = DateTime Function();
typedef IdGenerator = String Function();
typedef ToolLoader = Future<ToolEntry> Function(String id);
```

Uhr, ID-Erzeugung und Tool-Lader sind **Funktionen** statt Klassen. Das ist die leichteste Form der
Umkehrung: Im Test steht dort `() => DateTime(2026, 1, 1)` oder `() => 'id-1'`
([`test_services.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/test/support/test_services.dart)).

**Gegenbeispiel:**

```dart
// FALSCH: Widget erzeugt seine Abhängigkeit selbst
Future<void> _save() async {
  final prefs = await SharedPreferences.getInstance();   // Plugin im Widget, nicht ersetzbar
  prefs.setString('history', DateTime.now().toIso8601String());  // Zeit nicht kontrollierbar
}
```

**Grenzen im Prototyp:** Drei Stellen halten die Regel nicht ein.

1. `HistoryEntry.fromJson` in [`history.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/history.dart) (Zeile 37)
   ruft `DateTime.now()` als Rückfall auf, wenn ein gespeichertes Datum nicht lesbar ist
   (`DateTime.tryParse(...) ?? DateTime.now()`). Das ist ein Verstoß gegen
   [ARCH-013](../../spec/18-architekturqualitaet.md) und zugleich ein stiller Standardwert
   ([ERR-004](../../spec/06-fehler.md)): Ein kaputter Eintrag bekommt ein erfundenes Datum, statt aufzufallen.
   Gleiches Muster bei `id` und `toolId` (`?? ''`).
2. Der **Kern** liest globale generierte Listen. `validateValues` und `_check` greifen direkt auf
   `coordinateFormats`, `unitCategories` und `alphabets` zu. Diese Listen sind nicht injizierbar. Ein
   Test mit einer **anderen** Einheitenliste ist nicht möglich. Das ist eine bewusste Vereinfachung
   (die Listen sind Daten, die Tests brauchen die echten), aber streng gelesen ein verstecktes
   Abhängigkeitsziel.
3. `AppServices` enthält konkrete Klassen (`HistoryStore`, `UsageStore`, `FavoritesStore`) und keine
   Schnittstellen. Sie sind klein, nur über den `KeyValueStore` getestet, und im Test per `inMemoryServices`
   zusammengebaut. Ein zweiter Verlauf-Store ist bisher nicht nötig.

## 3. Abweichungen mit Begründung (Übersicht)

Die Leitplanke erlaubt Abweichungen, wenn sie begründet sind (Klasse A: eine Zeile, Klasse B und C: im ADR).
Die folgende Tabelle sammelt, was im Prototyp bewusst oder bekannt von der Lehre abweicht:

| Abweichung | Begründung | Wo festgehalten |
|---|---|---|
| Kein Use-Case-/Repository-/Mapper-Dreiklang | Zeremonie, die ein Tool teurer macht (T1) | AGENTS 5.8, Abschnitt 1.1 dieses Kapitels |
| Domäne und Anwendungsfall in einem Paket | `runValues` ist eine kurze Methode | [ADR-0002](../../adr/ADR-0002-schichten-pakete.md) |
| Kein eigenes Paket `ui_kit` und `platform` | drei Pakete reichen, Richtung bleibt gleich | [Kapitel 10](10-architektur.md), Abschnitt 2 |
| Reaktiver Zustand in der App, nicht im Kern | `ValueNotifier` ist Flutter und bricht P2 | [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md), [DELTA-032](../../spec/13-ui-delta.md) |
| Globale generierte Listen im Kern (`coordinateFormats` …) | Daten, kein Verhalten, Verbraucher brauchen nur die Liste | Abschnitt 2 (D), Grenze 2 |
| `AssetSource` mit nur `loadString` | YAGNI: Bytes kommen mit der ersten Symboltabelle mit Bildern | [ADR-0042](../../adr/ADR-0042-feldmodell-tool-arten.md) (Konsequenzen) |
| Material-Widgets in 16 Dateien der App direkt benutzt | Die Bibliothek ist die des Flutter-Teams (`package:material_ui`, UI-Spezifikation R1). Ein Rahmentausch betrifft Renderer und Theme, nie Tool-Ordner | Kommentar in [`analysis_options.yaml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/analysis_options.yaml), [Kapitel 75](75-abhaengigkeiten.md) |
| Relative Importe in `gcw_core` | Das ist die Regel: [ARC-011](../../spec/01-architektur.md) verlangt innerhalb eines Pakets relative, paketübergreifend `package:`-Importe | [Kapitel 10](10-architektur.md), Abschnitt 11 |

Die Lints `prefer_relative_imports` und `avoid_relative_lib_imports` aus ARC-011 fehlen in der `analysis_options.yaml`
des Prototyps; der Code hält die Regel trotzdem ein.

## 4. Änderungsimpact: was fasst man an?

Die Tabelle stellt die Erwartung der Spezifikation ([ARCH, Abschnitt 5](../../spec/18-architekturqualitaet.md))
dem tatsächlichen Stand des Prototyps gegenüber. „Generiert“ heißt: nicht eingecheckt, `dart run tool/gen.dart`
erzeugt es.

| Änderung | Erwartung (Spezifikation) | Prototyp: angefasste Dateien | Stimmt? |
|---|---|---|---|
| **neues Tool** (z. B. wie ROT-13) | nur Tool-Ordner und generierte Dateien | neuer Ordner: `definition.dart`, `model.dart`, `codec.dart`, `run.dart`, `l10n/en.arb`, ein Logiktest. Der UI-Test je Tool entsteht automatisch (`field_renderer_test.dart` läuft über `toolEntries`). | ja |
| **neue Zahlenfolge, neuer Decoder** | ein Eintrag | `members_data.dart` (eine `Choice`-Zeile), `members.dart` (eine Funktion), Texte. `members_consistency_test.dart` prüft Gleichheit. | ja, zwei Dateien im Tool-Ordner |
| **neues Koordinatenformat** | ein Eintrag | ein `CoordinateFormatInfo` in `contrib/coordinate_formats.dart` plus Texte | ja |
| **neue Einheit, Konstante, Alphabet** | ein Eintrag | `contrib/unit_categories.dart`, `contrib/constants.dart`, `contrib/alphabets.dart` plus Texte | ja |
| **neue Sprache** | Datei ablegen | `lib/l10n/app_<locale>.arb` (aus Crowdin), Generator läuft. Tool-Ordner unverändert. | ja |
| **neue Feldart** | Kern, UI-Renderer, Tests (bewusst breit) | `fields.dart`, `tool_form.dart`, `field_renderer.dart`, `openapi.dart`, Tests ([Kapitel 13](13-feldmodell.md)) | ja, vier Quelldateien |
| **neue `ToolOutput`-Variante** | Kern, UI, Server-JSON, Tests (bewusst breit) | `job.dart`, `result_view.dart` (`formatToolOutput`), `json.dart` (`outputJson`), und `openapi.dart` (Schema **von Hand**), Tests | ja, aber `openapi.dart` wird vom Compiler nicht gemeldet |
| **neue `ToolBody`-Variante** | Kern, UI-Renderer, Tests | `tool.dart`, `tool_page.dart`, `openapi.dart`, Tests | ja |
| **Theme, Schriftstufe, Sprache wechseln** | nur App-Rahmen und Tokens | [`theme.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/theme.dart), `app_scope.dart`. Farben stehen nur dort (`Colors.*` kommt nur in `theme.dart` vor, [THM-3](../../../ui/doc/spec/01-grundlagen.md)) | Farben und Abstände ja: Abstände in `gcw_app/lib` nutzen `GcwMetrics.space4` bis `space32` aus [`tokens.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/src/tokens.dart), die Teilfeld-Breiten des Koordinatenfelds `GcwMetrics.partMinWidth` (zentrale Theme-Konstanten fordert [U6](../../anforderungen.md)) |
| **externe Lib austauschen** (z. B. `shared_preferences`) | nur der Wrapper | `prefs_key_value_store.dart` (die einzige Datei mit dem Import) und eine Zeile in `AppServices.standard()` | ja |
| **externe Lib austauschen** (z. B. `material_ui`) | nur der Wrapper | 16 Dateien in `gcw_app/lib` importieren sie direkt | nein, **kein** Wrapper (Abschnitt 3) |
| **neuer Server-Endpunkt** | Server, Spezifikation, Tests | Zeile in `GcwApi.handle`, Eintrag in `openapi.dart`, `api_test.dart`, Spezifikation | ja |

Die zwei Zeilen mit „nein“ sind keine Katastrophe, aber Lücken, die man kennen sollte. Ein Impact
außerhalb dieser Tabelle ist nach der Spezifikation im Pull-Request zu begründen.

## 5. Stellen, die man vereinfachen könnte

Eine gute Architektur kennt ihre eigenen Kosten. Die folgenden Punkte würden Code oder Dateien sparen, haben
aber einen Preis. Sie sind **Kandidaten**, keine Beschlüsse; Änderungen an akzeptierten ADRs laufen nach dem
Freeze über einen neuen ADR.

| Stelle | Vereinfachung | Preis / Gegenargument | Einschätzung |
|---|---|---|---|
| `codec` als Flag **und** als Typ (`CodecTool`) | Flags aus dem Typ ableiten | Die App liest `toolDefinitions` (Daten) und darf den Typ nicht laden, ohne das Modul zu laden. Zwei Quellen für eine Aussage. | Flags behalten und **mit einem Test über alle `toolEntries`** absichern ([TOOL-030](../../spec/02-tool.md)). Der Kommentar in `tool.dart` nennt `tool_kind_test`, der Test existiert nicht. |
| `members_data.dart` und `members.dart` getrennt | eine Datei | Die Funktionen würden mit in die Definition geladen ([TOOL-023](../../spec/02-tool.md)) | getrennt lassen, `members_consistency_test.dart` sichert |
| `model.dart` je Tool, auch für ein Feld | `FieldValues` direkt durchreichen oder Records `({String input})` | Fachfunktionen wären nur noch mit `FieldValues` aufrufbar (privater Konstruktor). Tests wären schwerer. | Records als Modelle für Ein-Feld-Tools prüfen |
| `tool_entries.g.dart` neben `tool_summaries.g.dart` | Server und Tests nutzen `loadTool` (auf der VM ist `deferred` sofort geladen) | Tests würden `async`, und die Sonderregel „keine andere Datei importiert alle Tools“ ([TOOL-031](../../spec/02-tool.md)) hätte keine Ausnahme mehr | lohnt sich, sobald `tool_entries.g.dart` Ärger macht |
| Generator liest Quelltext mit regulären Ausdrücken | Analyzer benutzen | zusätzliche Abhängigkeit, längere Laufzeit ([Kapitel 15](15-generator.md), Abschnitt 7) | beibehalten, Schreibregeln dokumentiert |
| `ToolForm` mit zwei langen `switch` (Konstruktor, `_raw`) | ein kleiner Controller je Feldart | mehr Klassen, mehr Dateien. Die Kosten fallen erst bei einer zehnten Feldart an. | beibehalten, bei neuen Feldarten beobachten |
| `AppServices` reicht alles an `ToolPage` | `ToolPage` bekommt nur die drei benötigten Dienste | Konstruktoren werden länger | prüfen, wenn `AppServices` weiter wächst |
| `tab_host.dart` mit 529 Zeilen | Seitenleiste, Deeplink und Tab-Logik als eigene Dateien | mehr Dateien und Verweise | erster Kandidat, sobald der Rahmen wächst |
| drei Familien von Fehlern: `Result`, `AppException`, `RunEvent` | ein Typ | `Result` im Tool, `RunEvent` im Lauf haben verschiedene Aufrufer | beibehalten; `ToolEntry.runValues` macht daraus `RunDone`/`RunError` am Eingang |

> **Faustregel für Pull-Requests.** Wenn eine Änderung nur eine Zeile in einer `contrib/`- oder
> `members_data.dart`-Datei und die Texte berührt, ist die Architektur im Gleichgewicht. Wenn sie eine
> zentrale Liste, ein `switch` über einen Schlüssel oder `toolEntries` in App-Code berührt, ist sie es
> nicht.

## 5a. Die Architekturtests (ARCH-017 bis ARCH-035)
> **Änderung (Review R6, Schritt 6):** Bis R5 prüften nur wenige Tests Architekturregeln. Jetzt gibt es ein Inventar: jede maschinell prüfbare Regel hat einen Test **und** einen Selbsttest. Die Regeln stehen in [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) §6, das Inventar „Regel → Test → Lücke“ in §7.

**Warum?** Ein kleines Team kann nicht jede Importzeile im Review lesen. Die Regeln von Clean Architecture („Abhängigkeiten zeigen nach innen“) werden deshalb zu Tests, die bei jedem `dart test` mitlaufen. Ein Verstoß bricht den Build, nicht erst den Review.

**Wie sie funktionieren.** Die Tests lesen Quelltexte als Text. Die Hilfsfunktionen stehen in [`gcw_core/test/support/arch_scan.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/support/arch_scan.dart) (reine Funktionen: Kommentare entfernen, `import`/`export` finden, Textschlüssel finden). Die Regeln selbst stehen in [`architecture_rules_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/architecture_rules_test.dart) und laufen über **alle drei Pakete** (Kern, Server, App); der Server-Test `architecture_test.dart` ergänzt ARCH-030 (OpenAPI).

| Gruppe | Regeln | Was bewacht wird |
|---|---|---|
| Importgrenzen | [ARCH-017](../../spec/18-architekturqualitaet.md) bis [ARCH-019](../../spec/18-architekturqualitaet.md) | Kern ohne Flutter, `dart:io`, `dart:isolate`; App und Server importieren den Kern nur über `gcw_core.dart`; Server darf `dart:isolate` |
| Tool-Ordner | [ARCH-020](../../spec/18-architekturqualitaet.md) bis [ARCH-022](../../spec/18-architekturqualitaet.md) | Pflichtdateien, kein Tool importiert ein anderes, keine handgeschriebene Datei hängt von allen Tools ab |
| Wrapper und Texte | [ARCH-023](../../spec/18-architekturqualitaet.md), [ARCH-024](../../spec/18-architekturqualitaet.md) | externe Pakete nur in der Wrapper-Tabelle; Textschlüssel statisch und in `en` vorhanden |
| Struktur | [ARCH-025](../../spec/18-architekturqualitaet.md) bis [ARCH-029](../../spec/18-architekturqualitaet.md) | keine Importzyklen, ID-Schema, Tool-Art ↔ `codec`, generierte Dateien aktuell, verbotene APIs (`print`, `dart:mirrors`) |
| Server, Ausnahmen, Selbsttests | [ARCH-030](../../spec/18-architekturqualitaet.md) bis [ARCH-032](../../spec/18-architekturqualitaet.md) | OpenAPI passt zu `exposed`/`omitted`; Ausnahmen in `archExceptions`; jeder Regel-Selbsttest |
| Views und Maler | [ARCH-033](../../spec/18-architekturqualitaet.md) bis [ARCH-035](../../spec/18-architekturqualitaet.md) | nur `deferred`-Import aus `custom_views.g.dart`, keine Handregistrierung, feste Ordnertiefe ([Kapitel 25](25-views-und-maler.md)) |

**Selbsttests ([ARCH-032](../../spec/18-architekturqualitaet.md)).** Ein Scanner, der nichts findet, sieht aus wie ein Scanner, der alles gut findet. Deshalb hat jede Regel einen Test, der einen **absichtlich schlechten Beispielstring** durch dieselbe Funktion schickt und erwartet, dass sie meldet. Außerdem prüft ein Test, dass der Scanner Dateien aller drei Pakete wirklich sieht.

**Ausnahmen ([ARCH-031](../../spec/18-architekturqualitaet.md)).** Ein echter Verstoß, den man nicht sofort beheben kann, steht als `ArchException(regel, datei, datum, grund)` in der Liste `archExceptions`. Ein Eintrag, der nichts mehr ausnimmt, bricht den Test: So wächst die Liste nicht still. Im Prototyp ist sie **leer**; es gab keine Verstöße.

```dart
// packages/gcw_core/test/support/arch_scan.dart (sinngemäß)
const archExceptions = <ArchException>[]; // leer: keine Ausnahmen im Prototyp
```

**Nicht gebaut** (bewusst, siehe Inventar): `pubspec_test` für die Abhängigkeitsregeln (DEP-003/004/006/012/014/015), die `platform/`-Regeln ARC-012 bis ARC-014 (der Prototyp hat keinen `platform/`-Ordner), L10N-021.

## 6. Fazit

| Prinzip | Erfüllungsgrad im Prototyp | wichtigste offene Stelle |
|---|---|---|
| Abhängigkeitsregel (Clean Architecture) | hoch: durch `pubspec`, Compiler und Architekturtests erzwungen | Importregel ([ARC-011](../../spec/01-architektur.md)) ohne Lint im Prototyp |
| S, Single Responsibility | hoch bei Tool-Seite und Tool-Ordner, mittel beim Rahmen | `tab_host.dart` mit 529 Zeilen |
| O, Open/Closed | hoch für Einträge (Tools, Formate, Folgen, Einheiten) | handgeschriebenes Ausgabe-Schema in `openapi.dart` |
| L, Liskov | hoch für Tool-Arten, mittel für Ports | keine Contract-Tests, uneinheitliche Ausnahmetypen bei `AssetSource` |
| I, Interface Segregation | hoch (`RunContext`, `AssetSource`) | `KeyValueStore` mit sechs Methoden, `AppServices` als Sammelobjekt |
| D, Dependency Inversion | hoch an der Composition Root | `DateTime.now()` in `HistoryEntry.fromJson`, globale Listen im Kern |

Die Bewertung ist ein Befund am Prototyp, kein Urteil über das Zielbild: Die offenen Stellen sind klein,
benannt und ohne Umbau der Struktur zu beheben. Bei Widerspruch zwischen diesem Kapitel und der
Spezifikation gilt die Spezifikation.

Weiter mit [Kapitel 20](20-neues-tool.md): ein neues Tool anlegen, Schritt für Schritt.
