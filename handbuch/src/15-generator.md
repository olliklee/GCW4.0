# 15 · Der Generator: aus Ordnern wird die Registrierung
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Neubau nach Review R4) · Datum: 2026-12-02 · Betrifft: T1, T2, T3, T4, T6, P4
Verbindlich: [`spec/02-tool.md`](../../spec/02-tool.md) (TOOL-008 bis TOOL-010, TOOL-031, TOOL-035, TOOL-037, TOOL-038, TOOL-040), [`spec/17-erweiterungen.md`](../../spec/17-erweiterungen.md) (EXT-003, EXT-021, EXT-032), [ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md), [ADR-0040](../../adr/ADR-0040-generierte-dateien.md)

Im Bestand steht jedes Tool in einer Datei von mehr als 5000 Zeilen (`registry.dart`), und ein neues Tool
ändert sechs bis acht zentrale Dateien. Im Neubau gibt es diese Liste nicht mehr. Stattdessen liest ein
kleines Dart-Programm, der **Generator** (`tool/gen.dart`), die Tool-Ordner und schreibt die nötigen
Listen selbst. Dieses Kapitel erklärt, was der Generator liest und schreibt, welche Prüfungen er macht,
wie Lazy Loading im Web daraus entsteht, warum er kein `build_runner` benutzt und wie du einen neuen
Erweiterungspunkt anlegst. Danach kannst du den Generator ausführen, seine Fehlermeldungen lesen und
erklären, warum kein Tool eine zentrale Datei ändern muss. Wie ein Tool-Ordner aufgebaut ist, steht in
[Kapitel 12](12-tool-modell.md). Dart-Begriffe wie `deferred` erklärt die
[Referenz](96-dart-flutter-referenz.md).

## 1. Das Problem, das er löst

Die Anforderungen [T1](../../anforderungen.md) und [T2](../../anforderungen.md) verlangen zweierlei:
Ein neues Tool ist **ein Ordner** (keine Änderung an zentralen Dateien), und es gibt **keine monolithische
Registry**. Dart hat zur Laufzeit keine Reflection: In Flutter-Apps steht `dart:mirrors` nicht zur
Verfügung. Ein Programm kann also nicht beim Start „alle Tool-Klassen im Projekt suchen“. Irgendwann muss
jemand die Liste schreiben. Die Frage ist nur, wer.

[ADR-0040](../../adr/ADR-0040-generierte-dateien.md) vergleicht drei Wege:

| Weg | Wer pflegt die Liste? | Problem |
|---|---|---|
| A: Generator, Ausgabe **eingecheckt**, Drift-Test | der Generator, der Mensch checkt ein | jeder Tool-Pull-Request ändert dieselben zentralen Dateien, Merge-Konflikte |
| **B: Generator, Ausgabe nicht eingecheckt, im Build erzeugt** (gewählt) | der Generator, bei jedem Build | ein zusätzlicher Befehl vor dem ersten Analysieren |
| C: `build_runner` | das Paket `build_runner` | neue Abhängigkeit und Toolchain, mehr „Magie“ |

Die Aussage „ein Generator, der nur eine versteckte Registry erzeugt, ist keine Lösung“ aus T2 wird dadurch
erfüllt, dass der Generator **automatisch im Build läuft** und echte Pflegelast entfernt: Niemand schreibt
oder prüft eine Liste, niemand checkt Generat-Dateien ein, und ein Tool-Pull-Request enthält nur den neuen
Ordner ([TOOL-009](../../spec/02-tool.md), [TOOL-010](../../spec/02-tool.md)).

## 2. Eingaben und Ausgaben

Der Generator liegt in
[`packages/gcw_core/tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/tool/gen.dart) (320 Zeilen) und
benutzt nur `dart:io` und `dart:convert`. Er hat keine Abhängigkeit aus dem Pub-Verzeichnis und keine
Analyse-Bibliothek. Seine Eingaben sind Ordner und Dateien, seine Ausgaben sind Dart-Dateien in
`packages/gcw_core/lib/`:

| Eingabe (Quelle) | Ausgabe (`lib/…`) | Rolle der Ausgabe |
|---|---|---|
| `tools/**/definition.dart` und `tools/**/run.dart` | `tool_summaries.g.dart` | `toolDefinitions` (nur Daten) und `loadTool(id)` mit `deferred`-Importen |
| `tools/**/run.dart` | `tool_entries.g.dart` | `toolEntries`: alle Tools sofort, nur für Server und Tests |
| `l10n/common_en.arb` und `tools/**/l10n/en.arb` | `texts_en.g.dart`, `texts.g.dart` | englische Texte (Quelle), Sprachliste, `loadTexts` |
| `l10n/app_<locale>.arb` (Crowdin) | `texts_<locale>.g.dart` | eine Datei je Übersetzung, `deferred` geladen |
| `tools/**/contrib/coordinate_formats.dart` | `format_registry.g.dart` | `coordinateFormats` |
| `tools/**/contrib/unit_categories.dart` | `unit_registry.g.dart` | `unitCategories` |
| `tools/**/contrib/constants.dart` | `constant_registry.g.dart` | `constants` |
| `tools/**/contrib/alphabets.dart` | `alphabet_registry.g.dart` | `alphabets` |

Alle Ausgaben tragen als erste Zeile `// GENERIERT von tool/gen.dart – nicht bearbeiten (ADR-0040).`
([ARC-010](../../spec/01-architektur.md)). Sie sind **nicht eingecheckt**. Die `.gitignore` des Prototyps
schließt `packages/gcw_core/lib/*.g.dart` aus.

```mermaid
%% caption: Eingaben und Ausgaben des Generators. Links stehen Dateien, die Menschen schreiben, rechts die erzeugten Listen.
flowchart TB
  subgraph IN["Eingaben, von Menschen geschrieben"]
    I1["tools/**/definition.dart und run.dart"]
    I2["l10n/*.arb und tools/**/l10n/en.arb"]
    I3["tools/**/contrib/punkt.dart"]
  end
  GEN["tool/gen.dart"]
  subgraph OUT["Ausgaben in lib/, nicht eingecheckt"]
    O1["tool_summaries.g.dart"]
    O2["tool_entries.g.dart"]
    O3["texts.g.dart und texts_locale.g.dart"]
    O4["punkt_registry.g.dart je Erweiterungspunkt"]
  end
  I1 --> GEN
  I2 --> GEN
  I3 --> GEN
  GEN --> O1
  GEN --> O2
  GEN --> O3
  GEN --> O4
```

Jede Ausgabedatei hat **eine** Rolle. Der Grund steht im Kopfkommentar des Generators: Die App lädt beim
Start nur Definitionen (Daten) und Texte, Tool-Module erst beim Öffnen. Und `coords.dart` braucht nur die
Formatliste, nicht alle Tools. Hätte der Generator eine einzige große Datei geschrieben, müsste jeder
Verbraucher alles importieren („Dependency Inversion“ und kleine Schnittstellen,
[Kapitel 16](16-architektur-qualitaet.md)). Die Rollen sind in [TOOL-031](../../spec/02-tool.md) als Tabelle
festgeschrieben; **keine andere Datei darf alle Tools importieren**.

## 3. So benutzt du ihn

Der Generator läuft im Ordner `packages/gcw_core`:

```powershell
# im Ordner prototype/packages/gcw_core
dart run tool/gen.dart            # alle Dateien erzeugen (bereits mit dart format formatiert)
dart run tool/gen.dart --check    # nur prüfen, ob die vorhandenen Dateien aktuell sind
```

Die Ausgabe nach einem Lauf ist eine Zeile mit den Zählern, zum Beispiel
`generiert: 11 Tools, … Texte in 2 Sprachen, Erweiterungen coordinate_formats=1, unit_categories=1, constants=1, alphabets=1`.
Vergleiche die Zahl der Tools mit der Zahl deiner Tool-Ordner, wenn du etwas vermisst.

Du führst ihn aus:

- nach einem frischen Checkout, **bevor** du zum ersten Mal analysierst oder testest. Ohne Generat-Dateien
  findet der Analyzer die Importe in `gcw_core.dart` nicht. Das ist gewollt und in
  [ADR-0040](../../adr/ADR-0040-generierte-dateien.md) so dokumentiert;
- nachdem du einen Tool-Ordner, eine Beitragsdatei (`contrib/…`) oder eine `.arb`-Datei angelegt oder
  geändert hast;
- in der Pipeline: Die CI führt ihn vor `dart format`, `flutter analyze` und den Tests aus
  ([`.woodpecker.yml`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/.woodpecker.yml), [CI-006](../../spec/14-build-pipeline.md)).

`--check` schreibt nichts. Es erzeugt jede Datei im Speicher, formatiert sie und vergleicht sie mit der
vorhandenen. Weicht eine ab, bricht es mit `check-fehler: <Pfad> ist veraltet` ab. Seit ADR-0040 gibt es
keinen eingecheckten Stand mehr, der „driften“ könnte. `--check` bleibt als lokales Diagnosewerkzeug
(„habe ich vergessen zu generieren?“).

## 4. Ablauf des Generators

```mermaid
%% caption: Ablauf von main() in gen.dart. Jeder Prüffehler beendet den Lauf mit Exit-Code 1 und einer Meldung.
flowchart TB
  A["1. run.dart-Dateien sammeln, sortiert nach Pfad"]
  B["2. je Tool: createEntry vorhanden, Tool-ID einzigartig"]
  C["3. tool_summaries und tool_entries bauen"]
  D["4. ARB-Dateien lesen, Schlüssel prüfen, Texte je Sprache bauen"]
  E["5. je Erweiterungspunkt: contrib-Dateien sammeln, Liste bauen"]
  F["6. alle Ausgaben formatieren und schreiben oder vergleichen"]
  X["Abbruch mit Meldung"]
  A --> B --> C --> D --> E --> F
  B -.-> X
  D -.-> X
  E -.-> X
```

### Schritt 1 und 2: Tools finden und prüfen

```dart
// packages/gcw_core/tool/gen.dart (Auszug)
final runs = _files('lib/tools', (p) => p.endsWith('/run.dart'));
if (runs.isEmpty) _fail('keine Tools gefunden');
final ids = <String>{};
for (final run in runs) {
  if (!File(run).readAsStringSync().contains('ToolEntry createEntry()')) {
    _fail('$run: Top-Level-Funktion createEntry() fehlt (TOOL-038)');
  }
  if (!ids.add(_toolId(run))) _fail('doppelte Tool-ID ${_toolId(run)}');
}
```

Ein Tool *ist* für den Generator eine Datei namens `run.dart` unter `lib/tools/`. Er prüft nicht mit dem
Analyzer, sondern mit **Textsuche**: Der Quelltext von `run.dart` muss die Zeichenfolge
`ToolEntry createEntry()` enthalten. Name der Definition und ID liest er aus `definition.dart` ebenfalls
mit regulären Ausdrücken:

```dart
// packages/gcw_core/tool/gen.dart
String _definitionName(String run) {
  final text = File(_definitionPath(run)).readAsStringSync();
  final match = RegExp(r'(?:const|final)\s+(\w+)\s*=\s*ToolDefinition\(')
      .firstMatch(text);
  if (match == null) _fail('keine ToolDefinition in ${_definitionPath(run)}');
  return match.group(1)!;
}

String _toolId(String run) {
  final match = RegExp(r"\bid:\s*'([^']+)'")
      .firstMatch(File(_definitionPath(run)).readAsStringSync());
  if (match == null) _fail('keine id in ${_definitionPath(run)}');
  return match.group(1)!;
}
```

Daraus ergeben sich **drei Schreibregeln** für `definition.dart`, die nirgends als Compilerfehler
auftauchen, sondern als Generatormeldung:

1. Die Konstante muss mit `const NAME = ToolDefinition(` oder `final NAME = ToolDefinition(` beginnen, ohne
   Typangabe vor dem Namen (`const ToolDefinition rot13 = ToolDefinition(` würde nicht gefunden).
2. Die ID muss als `id: 'wert'` mit einfachen Anführungszeichen vorkommen. Das erste Vorkommen zählt.
3. Der Name der Konstante ist frei. `rot13Definition`, `divideDefinition` und so weiter sind eine
   Konvention, kein Muss. (Der ältere [ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md) verlangte den
   festen Namen `toolDefinition`; der Prototyp liest den Namen stattdessen aus.)

Die Pfadliste ist **sortiert** (`_files` ruft `.sort()` auf). Dadurch hängt die Reihenfolge der erzeugten
Listen weder vom Dateisystem noch vom Betriebssystem ab ([T3](../../anforderungen.md),
[TOOL-035](../../spec/02-tool.md)).

### Schritt 3: `tool_summaries.g.dart`

Für jedes Tool entstehen **zwei** Importe: die Definition normal (`as s0`) und das Modul `run.dart` als
`deferred` (`as d0`). Das erzeugt die Datei, die die App beim Start importiert:

```dart
// packages/gcw_core/lib/tool_summaries.g.dart (generiert, gekürzt)
// GENERIERT von tool/gen.dart – nicht bearbeiten (ADR-0040).
import 'src/tool.dart';
import 'tools/math/divide/definition.dart' as s6;
import 'tools/math/divide/run.dart' deferred as d6;
// … ein Paar je Tool …

/// Alle Tool-Definitionen (Metadaten, keine Logik).
final List<ToolDefinition> toolDefinitions = [
  s6.divideDefinition,
  // … ein Eintrag je Tool …
];

/// Lädt genau ein Tool-Modul und liefert seinen Eintrag.
Future<ToolEntry> loadTool(String id) async {
  switch (id) {
    case 'divide':
      await d6.loadLibrary();
      return d6.createEntry();
    // … ein Fall je Tool …
  }
  throw UnknownToolException(id);
}
```

`toolDefinitions` enthält nur Daten und ist beim Start sofort da, für Liste, Suche und Gruppen
([TOOL-040](../../spec/02-tool.md)). `loadTool(id)` lädt auf Anfrage **ein** Modul. Eine unbekannte ID
führt zu `UnknownToolException` ([TOOL-042](../../spec/02-tool.md)), mit der zum Beispiel ein alter Tab
oder Deeplink behandelt wird (`TabsController.load` und `openById` fangen genau diesen Typ).

### Schritt 3b: `tool_entries.g.dart`

```dart
// packages/gcw_core/lib/tool_entries.g.dart (generiert, gekürzt)
// Alle Tools sofort geladen: für Server und Tests, nie für die App.
import 'src/tool.dart';
import 'tools/math/divide/run.dart' as t6;
// … ein Import je Tool …

final List<ToolEntry> toolEntries = [
  t6.createEntry(),
  // … ein Eintrag je Tool …
];
```

Hier fehlt `deferred`, denn der Server ist ein Programm ohne Teildateien, und Tests sollen alle Tools
ohne `await` erreichen. Diese Datei ist die **einzige** Ausnahme von „keine Datei importiert alle Tools“, und
sie ist ausdrücklich nur für Server und Tests gedacht (Tabelle in
[TOOL-031](../../spec/02-tool.md)). Die App darf `toolEntries` nicht benutzen
([Kapitel 10](10-architektur.md), Abschnitt 10).

### Schritt 4: Texte

Die Texte kommen aus zwei Arten englischer Quellen und beliebig vielen Übersetzungen:

| Quelle | Inhalt | Beispiel |
|---|---|---|
| [`lib/l10n/common_en.arb`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/lib/l10n/common_en.arb) | Rahmen-Texte, Fehlertexte | `error_field_unknown` |
| `lib/tools/**/l10n/en.arb` | Texte **eines** Tools (T1) | `tool.rotation_rot13`, `rotation_rot13.input` |
| `lib/l10n/app_<locale>.arb` | Übersetzung (aus Crowdin) | `app_de.arb` |

```dart
// packages/gcw_core/tool/gen.dart (Auszug)
for (final file in sources) {
  for (final entry in _readArb(file).entries) {
    final existing = english[entry.key];
    if (existing != null && existing != entry.value) {
      _fail('Schlüssel doppelt mit anderem Text: ${entry.key} ($file)');
    }
    english[entry.key] = entry.value;
  }
}
```

Derselbe Schlüssel mit **gleichem** Text in zwei Dateien ist erlaubt (zwei Tools teilen sich einen Text).
Mit **verschiedenem** Text bricht der Generator ab. Eine Übersetzung darf keinen Schlüssel enthalten, der
im Englischen fehlt: `unbekannter Schlüssel in <Datei>: <Schlüssel>`. Schlüssel, die mit `@` beginnen, sind
ARB-Metadaten und werden übersprungen. Ein Wert, der kein Text ist, bricht ebenfalls ab
(`Nicht-String in <Datei>: <Schlüssel>`).

Ergebnis ist je Sprache eine Datei mit einer `const Map<String, String> texts` (Schlüssel alphabetisch
sortiert, damit Diffs klein bleiben) und ein Index:

```dart
// packages/gcw_core/lib/texts.g.dart (generiert)
import 'texts_en.g.dart' as en;
import 'texts_de.g.dart' deferred as de;

/// Englische Texte (Quelle).
const Map<String, String> englishTexts = en.texts;

/// Alle Sprachen, für die es Texte gibt.
const List<String> supportedLocales = ["en", "de"];

/// Lädt die Texte einer Sprache (unbekannt → Englisch).
Future<Map<String, String>> loadTexts(String locale) async {
  switch (locale) {
    case 'de':
      await de.loadLibrary();
      return de.texts;
  }
  return en.texts;
}
```

Englisch ist **immer** geladen und dient als Rückfall je Schlüssel (`tr` in `l10n.dart`:
gewählte Sprache, dann Englisch, dann der Schlüssel selbst). Jede weitere Sprache wird erst geladen, wenn
die Nutzerin sie wählt (`ensureLocale`). Eine zweite Sprache hinzufügen heißt also, `lib/l10n/app_<locale>.arb`
anzulegen und den Generator laufen zu lassen. Mehr dazu in [Kapitel 50](50-i18n.md).

### Schritt 4b: Views und Maler der App (R6)
> **Änderung (Review R6):** Neuer Schritt im selben Aufruf ([ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md), [BODY-012](../../spec/20-ausgabe-body.md) bis [BODY-014](../../spec/20-ausgabe-body.md), [NAV-034](../../spec/04-navigation.md), [ARCH-033](../../spec/18-architekturqualitaet.md) bis [ARCH-035](../../spec/18-architekturqualitaet.md)). Die ausführliche Erklärung steht in [Kapitel 25](25-views-und-maler.md).

Ein Tool mit eigener Oberfläche (`CustomBody`) oder eigener Symbolzeichnung (`SymbolTableBody`) legt in der **App** einen Ordner `gcw_app/lib/tools/<kategorie>/<id>/` mit `view.dart` und/oder `painter.dart` an. Niemand trägt sie irgendwo ein. Der Generator:

1. liest die Dateien (`parseAppToolFiles`) und prüft sie (`appToolProblems`): genau zwei Ordnerebenen tief, ein gleichnamiger Kern-Ordner, dessen Definition `CustomBody` (View) bzw. `SymbolTableBody` (Maler) nutzt, und eine Einstiegsfunktion `createView()` bzw. `createPainter()`;
2. schreibt daraus `gcw_app/lib/tools/generated/custom_views.g.dart` mit je einem **`deferred`**-Import pro Datei (Lazy Loading, P4, [Kapitel 25](25-views-und-maler.md));
3. meldet Fehler mit Dateinamen und bricht mit Exit-Code 1 ab; `--check` vergleicht wie bei den Kern-Dateien nur.

Ein neues Tool mit View fügt damit **nur seinen Ordner** hinzu; `custom_views.g.dart` ändert der Generator. Getestet wird er mit erfundenen Ordnern im Speicher (`generated_views_test.dart`, [TEST-039](../../spec/08-tests.md)).

### Schritt 5: Erweiterungspunkte

Ein **Erweiterungspunkt** ist eine Sammlung gleichartiger Einträge, die verschiedene Tool-Ordner beitragen
können (Koordinatenformate, Einheiten, Konstanten, Alphabete). Jeder Beitrag liegt in
`tools/**/contrib/<punkt>.dart` und enthält eine Liste mit dem festen Namen `<camelCase(punkt)>Contributions`:

```dart
// packages/gcw_core/lib/tools/science/unit_converter/contrib/unit_categories.dart (Auszug)
/// Name ist Vertrag mit `tool/gen.dart` (`<camelCase(Punkt)>Contributions`).
const List<UnitCategory> unitCategoriesContributions = [
  UnitCategory('length', 'unit.length', [
    UnitInfo('meter', 'unit.meter', 'm', factor: 1),
    UnitInfo('kilometer', 'unit.kilometer', 'km', factor: 1000),
    // …
  ]),
  // …
];
```

Der Generator kennt die vier Punkte aus einer Tabelle:

```dart
// packages/gcw_core/tool/gen.dart
/// Erweiterungspunkte: Dateiname im Ordner `contrib/` → (Typ, Typdatei, Liste).
///
/// Ein neuer Erweiterungspunkt ist **eine Zeile** hier plus seine Typdatei in
/// `lib/src/` (EXT-021). Ein neuer *Eintrag* braucht diese Datei nie.
const _extensionPoints = <String, (String, String, String, String)>{
  'coordinate_formats': (
    'CoordinateFormatInfo',
    'src/coords_types.dart',
    'coordinateFormats',
    'format_registry.g.dart',
  ),
  'unit_categories': (
    'UnitCategory',
    'src/units.dart',
    'unitCategories',
    'unit_registry.g.dart',
  ),
  // … constants, alphabets …
};
```

Jeder Eintrag der Tabelle ist ein **Record** aus vier Texten: Typname, Datei des Typs, Name der erzeugten
Liste, Name der Ausgabedatei. Daraus entsteht je Punkt eine Datei wie diese:

```dart
// packages/gcw_core/lib/unit_registry.g.dart (generiert)
import 'src/units.dart';
import 'tools/science/unit_converter/contrib/unit_categories.dart' as c0;

/// Alle Beiträge in Pfad-Reihenfolge, innerhalb einer Datei wie notiert.
final List<UnitCategory> unitCategories = [...c0.unitCategoriesContributions];
```

Der Generator verlangt, dass jede Beitragsdatei den Namen der Liste enthält, sonst meldet er
`<Datei>: Liste unitCategoriesContributions fehlt`. Die Reihenfolge ist **Pfadreihenfolge**, innerhalb einer
Datei die notierte ([TOOL-035](../../spec/02-tool.md), [EXT-032](../../spec/17-erweiterungen.md)). Für die
Koordinatenformate ist das wichtig, denn diese Reihenfolge ist die Auto-Erkennung beim Einfügen
([EXT-012](../../spec/17-erweiterungen.md)). Eine **fachliche** Reihenfolge soll nicht vom Dateinamen
abhängen, sondern über `order` ausdrücklich im Eintrag stehen (T3).

Warum liegt die Liste nicht in `src/coords.dart`? Weil die **Verbraucher** (`validateValues`, die Renderer,
`openapi.dart`) nur die Liste brauchen, nicht die Tools. Dabei importiert `src/` keine `*.g.dart`
([ARC-030](../../spec/01-architektur.md)): Sonst hinge der innere Kern von den Tool-Ordnern ab, die die Listen
füllen. `lib/catalogs.dart` (außerhalb von `src/`) baut aus den Listen ein `Catalogs`-Objekt; App und Server geben es
als `RunContext(catalogs: catalogs)` mit, und `validateValues` prüft dagegen. Ein Test kann so einen eigenen, kleinen
Katalog übergeben (`fields_test.dart`, „eigener Katalog“).

> **Ein neuer Erweiterungspunkt** besteht aus einer Typdatei in `gcw_core/lib/src/<name>.dart`, einer
> Zeile in `_extensionPoints`, einem `export` der Typdatei und der generierten Liste in `gcw_core.dart`,
> einer Zeile in der Tabelle von [EXT-021](../../spec/17-erweiterungen.md) und im ADR (vor dem Code) und
> einem Testfall in `registry_coverage_test.dart` (Tabelle `points`). Ein neuer **Eintrag** in einem
> bestehenden Punkt braucht nichts davon, nur eine Zeile in einer `contrib/…`-Datei. Siehe
> [Kapitel 58](58-erweiterungen.md).

### Schritt 6: formatieren und schreiben

```dart
// packages/gcw_core/tool/gen.dart
void _write(String path, String next, bool check) {
  final temp = File('$path.tmp')..writeAsStringSync(next);
  // Einheitlich formatieren, damit `dart format --set-exit-if-changed` grün bleibt.
  Process.runSync(Platform.resolvedExecutable, ['format', temp.path]);
  final formatted = temp.readAsStringSync();
  temp.deleteSync();
  final target = File(path);
  final current = target.existsSync() ? target.readAsStringSync() : '';
  if (check) {
    if (current != formatted) _fail('check-fehler: $path ist veraltet');
    return;
  }
  target.writeAsStringSync(formatted);
}
```

Der Generator formatiert jede Ausgabe mit `dart format`, bevor er sie schreibt. So scheitert die
Format-Stufe der CI nie an Generat-Dateien. Die Datei `<Pfad>.tmp` ist ein Zwischenschritt und wird sofort
wieder gelöscht.

## 5. Lazy Loading im Web (P4)

Die Anforderung [P4](../../anforderungen.md) verlangt, dass die Web-Variante nicht aus einer einzigen riesigen
JavaScript-Datei besteht. Die Grundlage ist das Dart-Sprachmittel **`deferred as`**: Ein Import mit
`deferred` wird nicht beim Start geladen, sondern erst, wenn Code `loadLibrary()` aufruft. Der Dart-Compiler
für JavaScript legt solche Bibliotheken in eigene Teildateien (`main.dart.js_<n>.part.js`).

```mermaid
%% caption: Beim Öffnen eines Tools lädt die App nur dessen Modul nach. Die Definitionen sind schon beim Start da.
sequenceDiagram
  participant H as Startseite
  participant C as TabsController
  participant G as loadTool in tool_summaries.g.dart
  participant M as Tool-Modul run.dart
  H->>C: openById(id)
  C->>G: services.loadTool(id)
  G->>M: loadLibrary()
  M-->>G: Teildatei geladen
  G->>M: createEntry()
  M-->>G: ToolEntry
  G-->>C: ToolEntry
  C-->>H: Vorschau-Tab mit ToolPage
```

Was **nicht** `deferred` ist, gehört zum Startbundle: `toolDefinitions` (also alle `definition.dart`), die
Verträge in `src/`, die englischen Texte und die generierten Listen der Erweiterungspunkte. Daraus
folgt die Regel [TOOL-023](../../spec/02-tool.md): `definition.dart` darf nur Daten importieren. Importierte
sie `run.dart`, zöge sie die Logik mit ins Startbundle und das Lazy Loading wäre wirkungslos. Der
Architekturtest in `gcw_core/test/architecture_test.dart` prüft genau das.

Der Spike [S-3](../../spikes/s3-deferred/README.md) hat die Wirkung gemessen (Flutter 3.50.0, Dart 3.14.0):
Der JS-Build erzeugt Teildateien und hält Modulcode aus `main.dart.js` heraus, der Wasm-Build bündelt alle
`deferred`-Module in `main.dart.wasm`. Deshalb ist **JS das Primärziel** für Lazy Loading
([BUILD-016](../../spec/09-build-server.md)). Auf Android, iOS und im Server ist `deferred` wirkungslos
(alles ist sofort da), der Code bleibt derselbe.

> **Warum `all_tools.dart`?** `toolEntries` importiert alle `run.dart` nicht verzögert. Deshalb exportiert
> `gcw_core.dart` sie nicht; Server und Tests holen sie über `package:gcw_core/all_tools.dart`, die App nie
> ([ARC-031](../../spec/01-architektur.md), geprüft in `architecture_test.dart`). Wenn du die Web-Größe messen willst, baue mit
> `flutter build web` im Ordner `packages/gcw_app` und prüfe, ob zu jedem Tool eine `.part.js`-Datei
> entsteht.

## 6. Assets: der Generator trägt Asset-Ordner ein (T6)

Die Anforderung [T6](../../anforderungen.md) will Symboltabellen mit vielen Bildern ohne einen Eintrag je
Datei in der `pubspec.yaml`. Im Prototyp liegt die Flaggen-Tabelle im Tool-Ordner
(`packages/gcw_core/lib/tools/symbols/flag_lookup/assets/flags.json`). Abschnitt „4. Assets“ in
[`tool/gen.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/tool/gen.dart) trägt **jeden** Ordner `lib/tools/**/assets/` in den
markierten Block der `pubspec.yaml` von `gcw_core` ein ([TOOL-014](../../spec/02-tool.md)):

```yaml
# packages/gcw_core/pubspec.yaml (Auszug, vom Generator geschrieben)
# BEGIN GENERATED ASSETS
flutter:
  assets:
    - lib/tools/symbols/flag_lookup/assets/
# END GENERATED ASSETS
```

`dart run tool/gen.dart --check` prüft den Block mit. Die `pubspec.yaml` der App enthält keine Tool-Assets
([TOOL-015](../../spec/02-tool.md)). Zur Laufzeit lädt `RootBundleAssetSource` den Pfad als
`packages/gcw_core/<pfad>`. Ein Ordnereintrag mit Schrägstrich am Ende nimmt in Flutter nur Dateien **direkt in**
diesem Ordner auf (nicht rekursiv). Der Generator trägt deshalb jeden `assets/`-Ordner einzeln ein. Die Dateien
`assets.g.dart` und `symbol_tables.g.dart` aus der Tabelle in [TOOL-031](../../spec/02-tool.md) sind weiterhin
„Zielbild, bei Bedarf“. Eine neue Datei im Generator **MUSS** dort eine Zeile bekommen.

## 7. Warum kein `build_runner` (T2)

`build_runner` ist das übliche Dart-Werkzeug für Code-Erzeugung, zum Beispiel für `json_serializable`. Es
ist hier nicht gewählt ([ADR-0040](../../adr/ADR-0040-generierte-dateien.md), Option C):

| Kriterium | `tool/gen.dart` (gewählt) | `build_runner` |
|---|---|---|
| Abhängigkeiten | keine (nur `dart:io`, `dart:convert`) | `build_runner` und Folgepakete, Annotationen im Kern |
| Einstiegshürde | ein Befehl, eine lesbare Datei | eigene Konzepte (Builder, `build.yaml`, Cache) |
| Laufzeit | wenige Sekunden | Analyzer-Lauf über das Projekt |
| Erweiterbar durch Hobby-Maintainer | Dart lesen genügt | Builder-API lernen |
| Prüfung | Textsuche, nur das Nötige | volle Analyse |
| Nachteil | reguläre Ausdrücke statt Analyzer, Schreibregeln (Abschnitt 4) | mehr „Magie“, Toolchain-Pflege |

Der Preis für die einfache Lösung sind die **Schreibregeln** aus Schritt 2: Der Generator liest Quelltext
mit regulären Ausdrücken und scheitert bei Abweichungen mit einer klaren Meldung, nicht still. Das ist ein
bewusster Tausch gegen Abhängigkeitsrisiko ([Q4](../../anforderungen.md), AGENTS 5.1).

## 8. Fehlermeldungen und ihre Ursachen

| Meldung | Ursache | Was tun |
|---|---|---|
| `keine Tools gefunden` | Aufruf aus dem falschen Ordner (der Generator liest relative Pfade `lib/tools`) | in `packages/gcw_core` starten |
| `<Pfad>/run.dart: Top-Level-Funktion createEntry() fehlt (TOOL-038)` | Funktion fehlt oder Schreibweise weicht ab | `ToolEntry createEntry() => const ToolEntry(...);` als Top-Level-Funktion |
| `doppelte Tool-ID <id>` | zwei Ordner nutzen dieselbe `id` | ID in einer Definition ändern ([TOOL-003](../../spec/02-tool.md)) |
| `keine ToolDefinition in <Pfad>/definition.dart` | Konstante nicht als `const`/`final NAME = ToolDefinition(` geschrieben (etwa mit Typangabe vor dem Namen) | Konstante ohne Typangabe so beginnen |
| `keine id in <Pfad>/definition.dart` | `id: 'x'` fehlt oder hat doppelte Anführungszeichen | einfache Anführungszeichen |
| `Schlüssel doppelt mit anderem Text: <Schlüssel> (<Datei>)` | zwei `.arb`-Quellen definieren denselben Schlüssel unterschiedlich | Schlüssel nach dem Schema `<toolId>.<feld>` benennen ([TOOL-016](../../spec/02-tool.md)) |
| `unbekannter Schlüssel in <Datei>: <Schlüssel>` | Übersetzung enthält einen Schlüssel ohne englischen Text | englischen Text ergänzen oder Schlüssel entfernen |
| `Nicht-String in <Datei>: <Schlüssel>` | ARB-Wert ist keine Zeichenkette | Wert als Text schreiben |
| `<Datei>: Liste <name>Contributions fehlt` | Beitragsdatei benennt die Liste anders | Name `<camelCase(punkt)>Contributions` verwenden |
| `check-fehler: <Pfad> ist veraltet` | nur mit `--check`: Datei weicht vom erzeugten Stand ab | `dart run tool/gen.dart` ohne `--check` |

Die Meldungen gehen auf `stderr` und der Prozess endet mit Exit-Code 1 (`_fail`). Eine ARB-Datei, die es
nicht gibt (zum Beispiel ein fehlendes `common_en.arb`), erzeugt dagegen die allgemeine
`FileSystemException` von Dart und keine eigene Meldung.

## 9. Was der Generator beweist und was ihn absichert

Der Generator selbst ist klein und wird durch einen Test gegengeprüft. `registry_coverage_test.dart`
([`gcw_core/test/registry_coverage_test.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_core/test/registry_coverage_test.dart))
prüft die Kette *Ordner → Generator → öffentliche API*:

| Prüfung | Was sie sicherstellt |
|---|---|
| jede `run.dart` steckt in `toolEntries` und `toolDefinitions`, gleiche IDs, gleiche Reihenfolge | der Generator hat kein Tool vergessen |
| jede `contrib/<punkt>.dart` steht in der erzeugten Datei | jeder Beitrag wird eingesammelt |
| jede englische Textquelle steht in `englishTexts` | kein Text geht verloren |
| jeder Schlüssel aus Definitionen und Beiträgen hat einen Text | `titleKey`, `labelKey`, Gruppen, Optionen, Einheiten, Konstanten, Alphabete, Formate sind übersetzbar |
| jede `app_<locale>.arb` steht im Katalog | Übersetzungen sind eingebunden |

Eine eigene Prüfung, dass ein neues Tool **keine** zentrale Datei ändert, gibt es als Test nicht. Sie ist die
Folge davon, dass es keine zentrale Datei mehr gibt, und lässt sich im Pull-Request an der Liste der
geänderten Dateien ablesen ([EXT-008](../../spec/17-erweiterungen.md), Diff-Prüfung).

## 10. Häufige Fehler

| Fehler | Folge | Richtig |
|---|---|---|
| Generat-Datei (`*.g.dart`) von Hand ändern | wird beim nächsten Lauf überschrieben | die **Quelle** ändern (Definition, `contrib`, `.arb`) und neu erzeugen |
| `*.g.dart` einchecken | Merge-Konflikte in jedem Tool-PR, verstößt gegen [TOOL-010](../../spec/02-tool.md) | `.gitignore` nicht umgehen |
| `createEntry` als Methode oder mit anderem Rückgabetyp | Generator findet sie nicht | Top-Level-Funktion mit `ToolEntry` |
| Beitragsliste anders benennen | Generator bricht ab | `<camelCase(punkt)>Contributions` |
| nach neuem Tool nicht generieren | Tool fehlt in Liste und Suche, Coverage-Test ist rot | `dart run tool/gen.dart` |
| `toolEntries` in App-Code verwenden | das Modul wandert ins Startbundle | `toolDefinitions` und `loadTool` ([TOOL-040](../../spec/02-tool.md)) |
| In `run.dart` des einen Tools `import` aus dem Ordner eines anderen | Architekturtest rot ([ARC-008](../../spec/01-architektur.md)) | gemeinsamen Code nach `_common/` |

## 11. Wo Spezifikation und Prototyp auseinanderlaufen

| Stelle | Befund |
|---|---|
| [ADR-0021](../../adr/ADR-0021-kern-infrastruktur.md) beschreibt Modi (`entries`, `families`, `groups`, `symbols`, `assets`, `text`, `search`, `openapi`, `unsupported`) und eine Bootstrap-Datei unter `.dart_tool/gen/`, die die Definitionen importiert und ausführt | Der Prototyp-Generator hat keine Modi und liest Quelltext mit regulären Ausdrücken. Er erzeugt genau die Dateien der Tabelle in [TOOL-031](../../spec/02-tool.md). Im Zielbild folgen `custom_views.g.dart`, `assets.g.dart`, `search_index.g.dart`, `symbol_tables.g.dart`. |
| [ARC-010](../../spec/01-architektur.md) nennt `packages/gcw_core/lib/*.g.dart` (Tabelle in TOOL-031) und im Zielbild einen markierten Asset-Block in `pubspec.yaml` | Der Prototyp legt alle Ausgaben direkt in `packages/gcw_core/lib/` ab (`*.g.dart`); den Asset-Block schreibt `tool/gen.dart` in `packages/gcw_core/pubspec.yaml`. |
| [TOOL-009](../../spec/02-tool.md) nennt `gen.dart --check` als Prüfweg, [TOOL-010](../../spec/02-tool.md) sagt, ein Drift-Test entfalle | Beides gilt nebeneinander. `--check` ist ein lokales Hilfsmittel, die CI führt es nicht aus (`.woodpecker.yml` ruft nur `dart run tool/gen.dart` auf). |
| [`prototype/README.md`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/README.md) und die Prototyp-Tabelle in [`spec/14-build-pipeline.md`](../../spec/14-build-pipeline.md) nennen als Generatorergebnis „8 Tools, 1 Formatbeitrag, 49 Texte“ | Der Quellcode enthält elf Tool-Ordner und je einen Beitrag zu vier Erweiterungspunkten. Die Zahlen in README und Tabelle sind veraltet. |
| [TOOL-014](../../spec/02-tool.md) nennt den Asset-Block in der `pubspec.yaml` von `gcw_core` | Umgesetzt: `tool/gen.dart` (Abschnitt „4. Assets“) schreibt ihn, `--check` prüft ihn. Es gibt kein eigenes `tool/gen_assets.dart`. |

Weiter mit [Kapitel 16](16-architektur-qualitaet.md): Wie gut hält die Architektur Clean Architecture und
SOLID tatsächlich ein, und wo weicht sie ab?
