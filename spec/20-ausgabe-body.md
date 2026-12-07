# 20 · Ausgabe (Anzeige-/Kopierwert) und Body-Varianten

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (R6 Schritt 3) · Datum: 2026-12-07 · Betrifft: U1, U2, U7, T1, T6, P2, Q1, Q2 · ADR-0046, ADR-0047

Ergänzt `UI-018/019` ([`05-ui.md`](05-ui.md)) und `TOOL-005/028` ([`02-tool.md`](02-tool.md)). `TOOL-029` und `TOOL-032` sind ENTFALLEN (siehe unten, BODY-007/009).

## 1. Ausgabe: Anzeigewert und Kopierwert

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| OUT-001 | Jedes `ToolOutput` MUSS `String? copy` (Kopierwert) und `String display` (Anzeigewert) liefern; Standard ist `display == copy`. `copy == null` heißt: kein Textwert. | Q1, U2, ADR-0046 | `output_test.dart` |
| OUT-002 | `copy` MUSS der **exakte, ungerundete und unformatierte** Wert sein und DARF NIE verlustbehaftet sein (Zahl: Rückparsen ergibt denselben Wert; keine Tausender-/Dezimalkomma-Formatierung). `display` DARF formatiert und gerundet sein. | Q1, ADR-0046 | `output_copy_property_test.dart` |
| OUT-003 | Kopieren, „Als Eingabe verwenden“, App-Zwischenablage (STATE-039) und Teilen-Text MÜSSEN `copy` verwenden, nie `display`. | U2, ADR-0046 | `widget_output_test.dart` |
| OUT-004 | `display` DARF im Kern NICHT von der Locale abhängen; sprachabhängige Zahlenformatierung ist Aufgabe der App. | P2, ADR-0046 | `imports_test.dart`, Review |
| OUT-005 | `SectionsOutput` MUSS je Abschnitt eigenes `copy`/`display` führen; „Alles kopieren“ MUSS die Abschnitts-`copy` durch eine Leerzeile getrennt ohne Beschriftung liefern (A-32). | U1, ADR-0046 | `output_test.dart` |
| OUT-006 | `TableOutput.copy` MUSS tabulatorgetrennter Text mit Kopfzeile sein; `PainterScene`/`Bytes` ohne Textdarstellung MÜSSEN `copy == null` haben, der Rahmen blendet den Kopieren-Knopf aus (Speichern/Teilen bleiben, A-33). | U1, ADR-0046 | `output_test.dart` |
| OUT-007 | Komplexe Ausgaben MÜSSEN als `CustomOutput(kind, data, copy, display)` geliefert werden; `data` MUSS JSON-serialisierbar sein. Die Darstellung zeichnet `ToolViewBuilder.buildOutput` (BODY-004); der Vertrag Anzeige/Kopie/Teilen bleibt gleich. | U1, P2, ADR-0046 | `custom_output_test.dart` |
| OUT-008 | Das Server-JSON MUSS in `value` immer den exakten `copy`-Wert tragen; `display` DARF nur geliefert werden, wenn er abweicht. `CustomOutput`: `{"type":"custom","kind":"…","value":"<copy>","data":{…}}`. | P2, ADR-0046 | `api_test.dart` |
| OUT-009 | Verlauf (`summary`) und Tab-Vorschau (NAV-031) MÜSSEN `display` nutzen; der Kopierwert DARF NICHT im Verlauf gespeichert werden (er wird neu berechnet). | U2, ADR-0046 | `history_test.dart` |

## 2. Body-Varianten

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| BODY-001 | `CustomBody` MUSS `kind` (`input` \| `output` \| `full`) deklarieren: `input` = eigene Eingabe, Standard-Ausgabe; `output` = Standard-Felder, eigene Ausgabe (`CustomOutput`); `full` = beides eigen (Karte, Formelrechner). | U1, U7, ADR-0047 | Compiler, `body_test.dart` |
| BODY-002 | Der wiederherstellbare Zustand eines `CustomBody`-Tools MUSS vollständig als `values` (`FieldSpec`s, JSON-serialisierbar) im Snapshot stehen; die View DARF keinen eigenen persistenten Zustand halten. | U2, U3, ADR-0047 | `custom_snapshot_test.dart` (Werte → Tab → Neustart → Werte) |
| BODY-003 | Auch `CustomBody`-Tools MÜSSEN `run` liefern (UI-019) und nutzen Lauf-Vertrag (RUN), `ToolOutput` (OUT), Tab-Vorschau, Verlauf, Teilen/Deeplink und Fehlerdarstellung unverändert. | Q1, P2, ADR-0047 | `contract_test.dart` |
| BODY-004 | Die View MUSS `ToolViewBuilder` implementieren: `build(context, ToolViewController)` (Eingabe), optional `buildOutput(context, ToolOutput, ToolViewController)` und `previewOf(values) → TabPreview?` (nur Text). `ToolViewController` bietet `values`, `setValue`, `runState`/`output` (lesend), `start`/`cancel`, `openTool` (NAV-023). | U1, ADR-0047 | `body_test.dart`, Review |
| BODY-005 | Die View MUSS unter `gcw_app` gespiegelt zum Tool-Pfad liegen und über die generierte, deferred `custom_views.g.dart` per Tool-ID registriert sein (NAV-016); der Start-Bundle DARF sie NICHT enthalten. | P4, T2, ADR-0047 | `registry_coverage_test.dart`, `bundle_report` |
| BODY-006 | Jedes `CustomBody`-Tool MUSS einen Snapshot-Test (BODY-002), einen vorschau-Test (`previewOf`) und den Standard-Lauftest haben und DARF nur mit `pumpTool` geprüft werden. | Q2, ADR-0047 | `custom_snapshot_test.dart` |
| BODY-007 | Die Zahl der `CustomBody`-Tools SOLL klein bleiben (Richtwert, A-31); es gibt **keine** Testgrenze. Wächst die Liste stark, SOLL ein neuer Body-Typ oder ein ADR erwogen werden. (ersetzt TOOL-029) | T1, ADR-0047 | Review (CHK-042) |
| BODY-008 | Neue Standard-Bodies (`SymbolTableBody` u. a.) MÜSSEN Daten sein; ihre Renderer liegen im `ui_kit`, nicht im Tool-Ordner (UI-022). | U1, ADR-0033/0047 | `body_test.dart` |

## 3. Symboltabellen

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| BODY-009 | Symboltabellen MÜSSEN `body: SymbolTableBody(assetFolder, alphabet, config)` verwenden; `config` kennt `case_sensitive`, `keep_case`, `ignore`, `translate`, `translation_prefix`, `special_mappings`. Der Renderer `SymbolTableView` liegt im `ui_kit`. (ersetzt TOOL-032) | T6, U1, ADR-0025/0047 | `symbol_tables_test.dart` |
| BODY-010 | Ausnahmen MÜSSEN über benannte Haken in `hooks.dart` des Tabellen-Ordners laufen: `encodeHook` (eigene Berechnung, heute 8 Sonderverschlüsselungen), `sortHook` (Sonderreihenfolge, heute 3 Sortierungen) und Sonderkonfiguration über `config`. `hooks.dart` DARF NICHT von der Definition importiert werden (TOOL-023). | T6, ADR-0047 | `architecture_test.dart`, `symbol_tables_test.dart` |
| BODY-011 | Symboltabellen MÜSSEN `server: omitted` bleiben (ADR-0030) und haben kein `run.dart` (TOOL-037); ein Haken macht daraus kein Server-Tool. (Prototyp: `flag_lookup` hat ein `run.dart` als Beleg des Asset-Ports und ist seit ADR-0052 `omitted`.) | P2, ADR-0030 | `api_test.dart` |

## 4. Generierte Views und Symbol-Maler (ADR-0051) [R6-S6b]

Präzisiert BODY-004/005 und NAV-016 (Ort der Datei, Einstiegsfunktion, Registrierung). Kern-Ordner bleibt der Regelfall (ADR-0045); der App-Ordner spiegelt ihn nur für Code, der Flutter braucht.

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| BODY-012 | Die View eines `CustomBody`-Tools MUSS als `gcw_app/lib/tools/<kategorie>/<id>/view.dart` liegen (gleiche Kategorie und ID wie der Kern-Ordner `gcw_core/lib/tools/<kategorie>/<id>/`) und die Top-Level-Funktion `ToolViewBuilder createView()` anbieten. Registriert wird sie **nur** durch den Generator (`dart run tool/gen.dart` in `gcw_core`) in `gcw_app/lib/tools/generated/custom_views.g.dart`; keine Datei DARF Tools mit View von Hand aufzählen (ARCH-034). `view.dart` ohne passende `CustomBody`-Definition ist ein Generatorfehler. | T1, T2, P4, ADR-0051 | `gen.dart --check` (ARCH-028), `architecture_rules_test.dart` (ARCH-035), `generated_views_test.dart` |
| BODY-013 | `SymbolEntry` MUSS reine Daten bleiben: `code`, `name` und optional `image` als **relativer** Asset-Pfad (relativ zur Wurzel von `gcw_core`, ohne Schema, ohne führenden `/`, ohne `..`, ohne `\`). Ein ungültiger Pfad MUSS als „kein Bild“ gelesen werden, nicht als Fehler. Der Kern DARF dafür weder `dart:ui` noch Flutter-Typen verwenden; `encodeHook`/`sortHook` (BODY-010) MÜSSEN textbasiert bleiben (`List<SymbolEntry>` → `List<SymbolEntry>`). | T6, P2, ADR-0051, ADR-0047 | `symbol_table_test.dart` (Kern), ARCH-017 |
| BODY-014 | Eine Symboltabelle, deren Verschlüsselung ein **Bild** erzeugt, MUSS den Maler in der UI-Schicht als `gcw_app/lib/tools/<kategorie>/<id>/painter.dart` mit `SymbolPainterBuilder createPainter()` liefern; registriert wie BODY-012 (deferred, generiert). Der Maler bekommt nur `SymbolPaintRequest(symbols, config, locale)`, MUSS eine Textalternative (`Semantics`-Label) haben, und die Textcodes MÜSSEN zusätzlich sichtbar bleiben. Fehlt der Maler oder schlägt das Laden fehl, zeigt `SymbolTableView` nur Text. Es gibt **keinen** Server-Weg (BODY-011, ADR-0030). | T6, U1, U7, P2, ADR-0051 | `symbol_table_test.dart` (App), ARCH-035 |

Konform (BODY-012):

```dart
// gcw_app/lib/tools/math/divide/view.dart
ToolViewBuilder createView() => const DivideView();
```

Nicht konform (ARCH-034): `const customViews = {'divide': DivideView(), 'slow_counter': CounterOutputView()};` in `gcw_app/lib/src/…`.

## 5. Binärausgabe (ADR-0052) [R6-S6b-B]
| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| OUT-010 | Bytes ohne Textform (Bild, Datei) MÜSSEN als `BinaryOutput(bytes, mime, name?)` geliefert werden: `copy == null` (OUT-006, A-33), `display` beschreibt die Datei kurz und ohne Locale (`name · 123 B`, sonst `mime · 123 B`, OUT-004). Ein Tool DARF Bytes nicht als Text oder Base64 in `TextOutput` tarnen. `BinaryOutput.toFile()` MUSS die Ausgabe als `FileValue` liefern (NAV-036). | U1, P2, ADR-0052 | `files_test.dart` („BinaryOutput“) |
| OUT-011 | Die App MUSS `BinaryOutput` mit `image/*` per `Image.memory` zeichnen (Pixelgrafik scharf, `semanticLabel` = Beschreibung, bei Dekodierfehler die Beschreibung statt Absturz), den Kopieren-Knopf ausblenden und jedes andere MIME nur als Beschreibung zeigen. Bild und Beschreibung stehen in einem Ergebnisabschnitt (`GcwResultSection.image`, `copyable: false`). Speichern und Teilen sind im Prototyp **nicht** umgesetzt (A-49). | U1, Q2, A-33, ADR-0052 | `files_app_test.dart` („Bildausgabe“) |
| OUT-012 | Das Server-JSON MUSS `{"type":"binary","value":{"name"?,"mime","size","data":<Base64>}}` sein, **ohne** `display`; das OpenAPI-Schema MUSS die Variante `binary` enthalten (BUILD-015, `outputSamples`). `value.data` MUSS wieder als Dateifeld (TOOL-055) einspeisbar sein. | P2, ADR-0052 | `files_api_test.dart` („Kreislauf“), `api_test.dart` (jede Art genau einmal) |
