# 25 · HowTo: Eigene Views und Symbol-Maler (generiert, lazy geladen)
Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Review R6, Schritt 6b-A) · Datum: 2026-12-08 · Betrifft: T1, T2, T6, U1, U7, P2, P4, Q1, Q2
Verbindlich: [`spec/20-ausgabe-body.md`](../../spec/20-ausgabe-body.md) (BODY-004, BODY-005, BODY-010–014), [`spec/04-navigation.md`](../../spec/04-navigation.md) (NAV-016, NAV-031, NAV-034), [`spec/18-architekturqualitaet.md`](../../spec/18-architekturqualitaet.md) (ARCH-017, ARCH-028, ARCH-033–035), [`spec/08-tests.md`](../../spec/08-tests.md) (TEST-039, TEST-040), [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md), [ADR-0047](../../adr/ADR-0047-body-varianten-komplexe-ein-ausgabe.md), [ADR-0045](../../adr/ADR-0045-ordner-pro-tool-paketschnitt.md), [ADR-0030](../../adr/ADR-0030-server-katalog.md)

> **Änderung (Review R6):** Neues Kapitel. Die Zuordnung „Tool → eigene View“ war im Prototyp eine handgeschriebene Liste. Jetzt erzeugt der Generator sie, und jede View wird erst beim Öffnen des Tools geladen. Symboltabellen bekommen einen Weg, Bilder zu malen, ohne dass der Kern Flutter kennt.

**Worum es geht und was du danach kannst.** Die meisten Tools brauchen keine eigene Oberfläche: Die Definition beschreibt Felder, und die App zeichnet daraus das Formular (Kapitel [12](12-tool-modell.md), [13](13-feldmodell.md)). Einige wenige Tools wollen mehr, etwa eine Eingabe „a ÷ b“ in einer Zeile oder ein großes Ergebnis. Dafür gibt es `CustomBody` mit einer **eigenen View**. Ähnlich bei Symboltabellen: Manche Verschlüsselungen erzeugen ein **Bild** statt einzelner Zeichen. Nach diesem Kapitel weißt du,

- wo die Datei einer eigenen View oder eines Malers liegt und wie sie heißt,
- warum es keine Liste gibt, in die du dein Tool einträgst,
- wie das Laden „erst beim Öffnen“ (Lazy Loading) im Web funktioniert und was der Nutzer dabei sieht,
- wie Kern (Daten) und Oberfläche (Bild) bei Symboltabellen zusammenarbeiten,
- wie du das alles testest und welche Fehler häufig sind.

Pfade stehen relativ zu `refactoring/arc/prototype/packages/`, Befehle sind für **Windows PowerShell** geschrieben.

## 1. Warum generierte Views?

Früher stand in der App eine Datei mit einer Zuordnung „Tool-ID → View“. Das wirkt harmlos, solange es zwei Einträge sind. Bei 800 Tools ist es die nächste zentrale Datei, die jeder anfassen muss ([T1, T2](../../anforderungen.md)). Und weil die Liste die Views direkt importierte, landete jede View im Start-Bundle der Web-App, auch wenn sie nie geöffnet wird ([P4](../../anforderungen.md)).

Darum gilt jetzt:

| Früher | Jetzt |
|---|---|
| Liste in `gcw_app/lib/src/views/custom_views.dart` | keine Liste; der Generator findet `view.dart`-Dateien ([BODY-012](../../spec/20-ausgabe-body.md)) |
| View-Code im Start-Bundle | je View ein `deferred`-Import, im Web ein eigenes Teilprogramm ([NAV-016](../../spec/04-navigation.md), [ARCH-033](../../spec/18-architekturqualitaet.md)) |
| Tippfehler in der ID fällt erst zur Laufzeit auf | der Generator bricht ab, wenn Ordner und Kern-Tool nicht zusammenpassen ([ARCH-035](../../spec/18-architekturqualitaet.md)) |

Der Generator ist derselbe, der schon Tools, Texte und Erweiterungspunkte sammelt (Kapitel [15](15-generator.md)). Du lernst also nichts Neues: gleicher Aufruf, gleicher `--check` in der CI.

```mermaid
%% caption: Der Generator liest View-, Maler- und Definitionsdateien und schreibt custom_views.g.dart.
flowchart LR
  V["gcw_app/lib/tools/&lt;kat&gt;/&lt;id&gt;/view.dart"] --> G["gcw_core/tool/gen.dart"]
  P["gcw_app/lib/tools/&lt;kat&gt;/&lt;id&gt;/painter.dart"] --> G
  D["gcw_core/lib/tools/&lt;kat&gt;/&lt;id&gt;/definition.dart"] -->|prüft Body| G
  G --> O["gcw_app/lib/tools/generated/custom_views.g.dart"]
```

*Eine Aussage: Aus den Ordnern entsteht die Registrierung, niemand schreibt sie von Hand.*

## 2. Wo liegt die View? Zwei Ordner mit gleichem Namen

Der Kern (`gcw_core`) ist **flutterfrei**: Er läuft auch im Server und in reinen Dart-Tests ([P2](../../anforderungen.md), [ARCH-017](../../spec/18-architekturqualitaet.md)). Eine View ist aber ein Flutter-Widget. Sie kann also nicht im Kern-Ordner des Tools liegen, ohne den Kern an Flutter zu binden. Spike S-11 hat gezeigt, dass lose Dateien außerhalb eines Pakets nicht kompilieren (Kapitel [12](12-tool-modell.md), [ADR-0045](../../adr/ADR-0045-ordner-pro-tool-paketschnitt.md)).

Die Lösung ist ein **gespiegelter Ordner** im App-Paket, mit genau derselben Kategorie und ID ([BODY-012](../../spec/20-ausgabe-body.md), Annahme A-43):

```text
gcw_core/lib/tools/math/divide/        ← Logik, Definition, Texte (wie jedes Tool)
├─ definition.dart   (body: CustomBody(kind: CustomKind.input, …))
├─ model.dart
├─ run.dart
└─ l10n/en.arb
gcw_app/lib/tools/math/divide/         ← nur das, was Flutter braucht
└─ view.dart         (ToolViewBuilder createView())
```

Das ist die ehrliche Gegenrechnung: Ein Tool mit eigener View hat zwei Ordner gleichen Namens. Für den Regelfall (Formular, Tabelle, Symboltabelle ohne Bild) bleibt es bei **einem** Ordner im Kern ([TOOL-045](../../spec/02-tool.md)). Der Generator prüft, dass die Spiegelung stimmt, du musst sie dir nicht merken.

## 3. Schritt für Schritt: ein Tool bekommt eine eigene View

Beispiel: Das Tool `divide` soll Zähler und Nenner nebeneinander mit einem „÷“ dazwischen zeigen.

**Schritt 1: Die Definition sagt „eigene Eingabe“.** In `gcw_core/lib/tools/math/divide/definition.dart` steht `body: CustomBody(kind: CustomKind.input, fields: [...])`. Die Felder bleiben Standardfelder: Sie sind der Zustand, den Tabs, Verlauf und Links speichern ([BODY-002](../../spec/20-ausgabe-body.md)). `kind` ist `input` (eigene Eingabe), `output` (eigene Ausgabe) oder `full` (beides, [BODY-001](../../spec/20-ausgabe-body.md)).

**Schritt 2: Die View-Datei anlegen.** Neu ist nur [`gcw_app/lib/tools/math/divide/view.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tools/math/divide/view.dart):

```dart
import '../../../src/views/tool_view.dart';

/// Einstieg für den Generator (BODY-012).
ToolViewBuilder createView() => const DivideView();

final class DivideView extends ToolViewBuilder {
  const DivideView();
  @override
  Widget? build(BuildContext context, ToolViewController c) => Row(children: [
    Expanded(child: c.field('numerator')), const Text('÷'),
    Expanded(child: c.field('denominator')),
  ]);
}
```

`c.field(id)` liefert das **Standard-Widget** des Feldes, mit Fehlermarkierung und Kontextmenü. Du ordnest Felder neu an, statt sie nachzubauen ([BODY-004](../../spec/20-ausgabe-body.md)). Werte setzt du mit `c.setValue(id, wert)`; einen eigenen, gespeicherten Zustand hat die View nicht.

**Schritt 3: Generator laufen lassen.**

```powershell
cd refactoring\arc\prototype\packages\gcw_core
dart run tool/gen.dart          # schreibt auch ..\gcw_app\lib\tools\generated\custom_views.g.dart
dart run tool/gen.dart --check  # CI: bricht ab, wenn etwas veraltet ist
```

**Schritt 4: Testen.** Der Standard-Test mit `pumpTool` reicht, die View ist dann schon geladen (Abschnitt 7):

```dart
testWidgets('divide: a ÷ b nebeneinander', (tester) async {
  await pumpTool(tester, 'divide');
  expect(find.byKey(const ValueKey('view.divide')), findsOneWidget);
});
```

Mehr ist nicht zu tun. Du hast **keine** Datei außerhalb deiner beiden Tool-Ordner geändert. Die generierte Datei sieht danach etwa so aus (gekürzt):

```dart
import '../math/divide/view.dart' deferred as v1;
const Set<String> customViewIds = {'slow_counter', 'divide'};
Future<ToolViewBuilder> loadCustomViewModule(String id) async {
  switch (id) {
    case 'divide':
      await v1.loadLibrary();
      return v1.createView();
  }
  throw ArgumentError.value(id, 'id', 'keine View');
}
```

## 4. Lazy Loading: was beim Öffnen passiert

`deferred as` heißt: Dart lädt den Code dieser Datei erst, wenn `loadLibrary()` aufgerufen wird. Auf Android und iOS ist das praktisch sofort. Im **Web** baut `flutter build web` für jede deferred Datei ein eigenes Teilprogramm `main.dart.js_<n>.part.js`, das der Browser erst beim ersten Öffnen nachlädt. Im Prototyp gemessen: 24 Teilprogramme; `divide`, `slow_counter` und der Flaggen-Maler stehen jeweils in einem eigenen Teil und nicht in `main.dart.js` ([ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md), Konsequenzen).

```mermaid
%% caption: Eine eigene View wird erst beim Öffnen des Tools nachgeladen; bis dahin zeigt die Seite einen Platzhalter.
sequenceDiagram
  participant N as Nutzer
  participant S as ToolPage
  participant C as custom_views.dart
  participant G as custom_views.g.dart
  N->>S: öffnet divide
  S->>C: ensureCustomView(definition)
  S-->>N: Platzhalter „Ansicht wird geladen …“
  C->>G: loadCustomViewModule("divide")
  G->>G: loadLibrary()
  G-->>C: DivideView
  C-->>S: View gemerkt
  S-->>N: eigene Eingabe
```

*Eine Aussage: Die View kommt erst beim Öffnen; bis dahin sieht der Nutzer einen Platzhalter.*

Was der Rahmen garantiert ([NAV-034](../../spec/04-navigation.md)):

| Situation | Verhalten |
|---|---|
| View wird geladen | Platzhalter mit Fortschrittskreis (`view.loading`) an der Stelle der Eingabe |
| View geladen | wird je Tool-ID gemerkt; der nächste Tab mit demselben Tool zeigt sie sofort |
| Laden schlägt fehl (z. B. Netz weg im Web) | Standardformular erscheint, der Fehler geht an den globalen Fehlerabfang (Kapitel [40](40-fehler.md)), nichts wird verschluckt; beim nächsten Öffnen wird neu versucht |
| Tool ohne View | nichts wird geladen, Standardformular |
| Tabs-Sheet nach Neustart | die Vorschau nutzt die View erst, wenn sie geladen ist; der `TabsController` lädt die Views offener Tabs im Hintergrund nach ([NAV-031](../../spec/04-navigation.md)) |

Die Tool-Logik selbst (`run.dart`) wird schon seit jeher getrennt nachgeladen (`loadTool`, [TOOL-040](../../spec/02-tool.md)). View und Logik sind also zwei unabhängige Teile; der Lauf startet, auch während die View noch lädt.

## 5. Symboltabellen: der Kern liefert Daten, die Oberfläche malt

Eine Symboltabelle ist eine Liste von Einträgen: Code (z. B. `DE`), Name (`Germany`) und optional ein Bild. Die meisten der über 370 Tabellen zeigen einfach Bild für Bild. Acht Tabellen des Bestands malen aber aus dem ganzen Text **ein** Bild (Farbwaben, Größen, Punktmuster; [ADR-0047](../../adr/ADR-0047-body-varianten-komplexe-ein-ausgabe.md) Nr. 6). Bisher war offen, wo dieser Code wohnt. Die Maintainer haben entschieden: Symboltabellen haben **keinen Server-Weg** (`omitted`, [ADR-0030](../../adr/ADR-0030-server-katalog.md)), also gehört das Malen in die Oberfläche.

```mermaid
%% caption: Symboltabelle: Hooks und Maler zwischen Eingabetext und Anzeige.
flowchart LR
  T["Eingabetext"] --> E["encodeHook (Kern, Text)"]
  E --> F["List&lt;SymbolEntry&gt;"]
  F --> X["Textcodes (immer sichtbar)"]
  F --> M["SymbolPainterBuilder (App, Bild)"]
```

*Eine Aussage: Der Kern rechnet die Folge, die App macht daraus ein Bild.*

| Schicht | Was | Regel |
|---|---|---|
| Kern | `SymbolEntry(code, name, image?)`; `image` ist ein **relativer** Asset-Pfad, nie ein Bildobjekt | [BODY-013](../../spec/20-ausgabe-body.md) |
| Kern | `sortHook`, `encodeHook` in `hooks.dart`: Text rein, Liste von Einträgen raus | [BODY-010](../../spec/20-ausgabe-body.md) |
| App | `SymbolTableView` (für alle Tabellen): Chips, Antippen hängt den Code an, Textfolge | [BODY-009](../../spec/20-ausgabe-body.md) |
| App | optional `painter.dart` mit `SymbolPainterBuilder createPainter()`: Folge → Bild | [BODY-014](../../spec/20-ausgabe-body.md) |

Warum ist `image` nur ein Pfad? Der Kern darf `dart:ui` nicht kennen ([ARCH-017](../../spec/18-architekturqualitaet.md)), und ein Pfad lässt sich in Tests, im Server und in der App gleich behandeln. Unsichere Pfade (`/…`, `..`, `https:`, `\`) liest der Kern als „kein Bild“ statt als Fehler, damit eine kaputte Zeile nicht die ganze Tabelle verliert.

**Schritt für Schritt: ein Maler für `flag_lookup`.** Das Beispiel zeichnet die Länderfolge als Streifen farbiger Kacheln; Bilddateien braucht es nicht.

1. Der Kern bleibt, wie er ist: `flag_lookup/hooks.dart` liefert `encodeFlags` (zwei Buchstaben = ein Land).
2. Neu ist nur [`gcw_app/lib/tools/symbols/flag_lookup/painter.dart`](https://github.com/S-Man42/GCW4.0/blob/main/refactoring/arc/prototype/packages/gcw_app/lib/tools/symbols/flag_lookup/painter.dart):

   ```dart
   SymbolPainterBuilder createPainter() => const FlagStripPainterBuilder();

   final class FlagStripPainterBuilder extends SymbolPainterBuilder {
     const FlagStripPainterBuilder();
     @override
     Widget? build(BuildContext context, SymbolPaintRequest r) => r.symbols.isEmpty
         ? null
         : Semantics(label: r.symbols.map((s) => s.code).join(' '), excludeSemantics: true,
             child: CustomPaint(painter: FlagStripPainter([for (final s in r.symbols) s.code], …)));
   }
   ```
3. Generator laufen lassen (wie in Abschnitt 3). `custom_views.g.dart` bekommt `symbolPainterIds = {'flag_lookup'}` und einen deferred Import.
4. `SymbolTableView` lädt den Maler im Hintergrund (`ensureSymbolPainter`) und zeigt sein Bild **unter** der Textfolge. Die Codes bleiben sichtbar, und das Bild hat eine Textalternative für Screenreader ([BODY-014](../../spec/20-ausgabe-body.md)).

Der Server bleibt unberührt. Hinweis zum Prototyp: `flag_lookup` hat zusätzlich ein `run.dart` (Nachschlagen eines Codes), ist im Server aber `omitted` (`POST /tools/flag_lookup` → 404, [BODY-011](../../spec/20-ausgabe-body.md), seit Schritt 6b-B, [ADR-0052](../../adr/ADR-0052-dateien-assetref-teilergebnisse.md) Nr. 8); der Asset-Port des Servers bleibt durch einen eigenen Test belegt (Kapitel [26](26-dateien-bilder-teilergebnisse.md)).

## 6. Wer prüft was?

```mermaid
%% caption: Wer prüft was: Generator und Architekturtests sichern die Regeln für Views und Maler.
flowchart TB
  A["Generator (gen.dart)"] -->|bricht ab| R1["falscher Ordner, falscher Body, kein createView()"]
  B["ARCH-033"] -->|Test rot| R2["View ohne deferred oder von Hand importiert"]
  C["ARCH-034"] -->|Test rot| R3["Datei zählt Tools mit View auf"]
  D["ARCH-028"] -->|Test rot| R4["custom_views.g.dart veraltet"]
```

*Eine Aussage: Jede typische Abweichung fällt an genau einer Stelle auf.*

| Prüfung | Datei | Regel |
|---|---|---|
| Generator-Selbsttest mit erfundenen Ordnern (kein Schreiben ins Projekt) | `gcw_core/test/generated_views_test.dart` | [TEST-039](../../spec/08-tests.md) |
| echte App-Ordner, Importe, Handlisten | `gcw_core/test/architecture_rules_test.dart` | [ARCH-033–035](../../spec/18-architekturqualitaet.md) |
| Lazy Loading, Platzhalter, Ladefehler | `gcw_app/test/custom_views_test.dart` | [NAV-034](../../spec/04-navigation.md) |
| Maler zeichnet, Textalternative, Textcodes bleiben | `gcw_app/test/symbol_table_test.dart` | [BODY-014](../../spec/20-ausgabe-body.md) |
| Bild-Referenz nur relativ | `gcw_core/test/symbol_table_test.dart` | [BODY-013](../../spec/20-ausgabe-body.md) |

## 7. Tests mit deferred Code

Im Widget-Test läuft die Zeit „gefälscht“: `pumpAndSettle` treibt Timer und Animationen an, aber nicht das Laden einer deferred Bibliothek. Ein Test, der eine View erst beim Öffnen lädt, würde endlos auf den Platzhalter warten. Deshalb lädt die Hilfsfunktion `preloadViews` in `gcw_app/test/support/pump.dart` **alle** deferred Teile (Views, Maler, Sprachen) vorab im echten Ereignis-Loop (`tester.runAsync`); `pumpTool` und `pumpApp` rufen sie automatisch auf ([TEST-040](../../spec/08-tests.md)). Für dich als Tool-Autor heißt das: nichts zu tun.

Wer den Platzhalter selbst prüfen will, ersetzt den Lader (`viewModuleLoader`) und gibt die View erst frei, wenn der Test es will (Beispiel in `custom_views_test.dart`, „Platzhalter, solange die View lädt“). Mit `resetViewCache()` in `setUp` startet jeder Test ohne gemerkte Views.

## 8. Häufige Fehler

| Symptom | Ursache | Abhilfe |
|---|---|---|
| Generator: „kein Tool-Ordner gcw_core/lib/tools/…“ | Kategorie oder ID im App-Ordner weicht vom Kern ab (z. B. `maths/` statt `math/`) | Ordner umbenennen; die ID ist der Ordnername ([ARCH-020](../../spec/18-architekturqualitaet.md)) |
| Generator: „die Definition nutzt kein CustomBody“ | `view.dart` für ein Formular-Tool, oder `painter.dart` für ein Nicht-Symboltabellen-Tool | Body in der Definition setzen oder Datei entfernen |
| Generator: „Top-Level-Funktion createView() fehlt“ | Klasse da, Einstieg vergessen | `ToolViewBuilder createView() => const MyView();` ergänzen |
| Generator: „gehört nach gcw_app/lib/tools/&lt;kategorie&gt;/&lt;id&gt;/“ | Datei eine Ebene zu tief (`…/ui/view.dart`) | Datei direkt in den Tool-Ordner legen; Hilfsdateien dürfen in Unterordner |
| Test ARCH-033 rot | View aus `lib/src/…` direkt importiert | nur über `custom_views.dart` (`ensureCustomView`) zugreifen |
| Test ARCH-034 rot | eine Map oder `switch` mit mehreren View-Tool-IDs in einer handgeschriebenen Datei | Liste löschen; der Generator kennt die IDs (`customViewIds`) |
| Test ARCH-028 rot | Generator nach dem Anlegen nicht gelaufen | `dart run tool/gen.dart` |
| Widget-Test hängt bei `pumpAndSettle` | eigener Test-Rahmen ohne `preloadViews` | `pumpTool`/`pumpApp` nutzen oder `preloadViews(tester)` vorab aufrufen |
| Tabs-Sheet zeigt nach Neustart kurz die Standardvorschau | View noch nicht nachgeladen | gewollt; nach dem Nachladen erscheint die eigene Vorschau |
| Maler-Bild fehlt, Text da | Maler leer (`null` bei leerer Folge) oder Ladefehler (siehe Fehlerprotokoll) | Folge prüfen; Ladefehler stehen im globalen Fehlerabfang |
| Im Kern `import 'dart:ui'` für Bilder | Bild im Kern erzeugt | Kern liefert nur `image`-Pfad und Folge; malen in `painter.dart` ([BODY-013](../../spec/20-ausgabe-body.md)) |

## 9. Grenzen und Ausblick

- `SymbolEntry.image` wird gelesen und geprüft, aber im Prototyp nicht angezeigt; die Anzeige kommt mit dem Bild-ZIP der Symboltabellen (Kapitel [22](22-symboltabellen.md)) und dem Datei/Bild-Spike (`AssetRef`, [NAV-029](../../spec/04-navigation.md)).
- Ob die acht Bestands-Maler alle in „Folge + `config`“ passen, ist nicht je Maler geprüft (Annahme A-44 in [`offene-fragen.md`](../../offene-fragen.md)).
- Sollten Tools mit eigener View zahlreich werden, kann Variante V5 (eigene Pakete je Tool) nach Spike S-14 die Spiegelung ablösen. Der Vertrag `createView()`/`createPainter()` bleibt dabei gleich ([ADR-0045](../../adr/ADR-0045-ordner-pro-tool-paketschnitt.md), [ADR-0051](../../adr/ADR-0051-generierte-views-und-symbolmaler.md)).
