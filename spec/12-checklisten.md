# 12 · Checklisten

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: T1–T6, U1–U7, Q1–Q4, P1–P5

## 1. Neues Tool

| ID | Schritt | Prüfweg |
|---|---|---|
| CHK-001 | Ordner `packages/gcw_core/lib/tools/<kategorie>/<tool_id>/` anlegen. | `tool_layout_test.dart` |
| CHK-002 | `logic/` als reines Dart schreiben, mit Unit-Tests (`dart test`). | `dart test` |
| CHK-003 | `definition.dart` mit `FormBody`/`FamilyBody` und stabilen Feld-IDs (`FieldSpec`); `model.dart` mit dem Modell. | `fields_test.dart` (Feld-IDs) |
| CHK-004 | `definition.dart` (Kategorie, Gruppen, `order`, `keywords`, `server`, ggf. `codec`, Lizenzen). | `registry_test.dart` |
| CHK-005 | `l10n/en.arb` mit statischen Schlüsseln nach TOOL-016 (`tool.<id>`, `<id>.<feld>`, `<id>.keywords`). | `registry_coverage_test.dart` |
| CHK-006 | Assets nur in `assets/` des Tool-Ordners. | `assets_test.dart` |
| CHK-007 | Generator laufen lassen: `dart run tool/gen.dart` (ein Einstieg, alle Ausgaben; `*.g.dart` nicht einchecken, den Asset-Block der `pubspec.yaml` schon, TOOL-010). | `registry_coverage_test.dart` |
| CHK-008 | GUI-Smoke-Test mit `pumpTool` schreiben. | `flutter test` |
| CHK-009 | Keine Änderung an Registry, Startseite, Suchdateien oder `pubspec` von Hand. | Review |

## 2. Neue Zahlenfolge

| ID | Schritt | Prüfweg |
|---|---|---|
| CHK-010 | Neues Familienmitglied als Datensatz in der Familienquelle + Logik anlegen; **kein** eigener Tool-Ordner (TOOL-001). | `family_test.dart` |
| CHK-011 | Grenzen am gemeinsamen Feld (`IntegerFieldKind(min, max)`), Texte, Keywords eintragen; Monotonie für „Vorkommen suchen“ prüfen (EXT-025). | `family_coords_test.dart` |
| CHK-012 | Generator laufen lassen; fünf Werkzeuge und Gruppe prüfen. | `registry_coverage_test.dart` |
| CHK-013 | Parameterisierten Test über alle Mitglieder ergänzen. | `flutter test` |

## 3. Neues Koordinatenformat / Symboltabelle / Multitool

| ID | Schritt | Prüfweg |
|---|---|---|
| CHK-014 | Format: Definition mit Parser/Formatter/Erkennung; optionales UI-Widget; Generator. | `coords_test.dart` |
| CHK-015 | Symboltabelle: Ordner mit `config.file`, ZIP(s), `logo.png`, Texte; Generator. | `symbol_tables_test.dart` |
| CHK-016 | Multitool: `Choice` in `multi_tool/members_data.dart`, Funktion in `members.dart`, Text in `l10n/en.arb`; Konsistenztest grün. | `members_consistency_test.dart` |

## 4. Neue Sprache / neue Abhängigkeit

| ID | Schritt | Prüfweg |
|---|---|---|
| CHK-017 | Sprache: Locale-Datei ablegen (aktive Liste wird daraus abgeleitet), Crowdin-Datei, Fallback prüfen. | `l10n_test.dart` |
| CHK-018 | Abhängigkeit: Checkliste (DEP-002), exakter Pin, Wrapper, Klassenliste, Audit-Test. | `pubspec_test.dart` |

## 5. Code-Review

| ID | Prüfung | Prüfweg |
|---|---|---|
| CHK-019 | Keine zentralen Tool-Listen, keine zusammengesetzten i18n-Schlüssel, keine direkten Material-Widgets. | Review |
| CHK-020 | Kein leeres `catch`, kein `print`, keine stillen Defaults; erwartete Fehler als `Result`. | Review |
| CHK-021 | ENTFALLEN (Maintainer 2026-12-02: GC Wizard hat keine vertraulichen Eingabefelder). | – |
| CHK-022 | Importregeln, Klassen (a/b), `// EXCEPTION`/`// GCW-STYLE`/`// GCW-DATA-COLOR` vorhanden. | `imports_test.dart` |
| CHK-023 | Tests vorhanden (Logik + Smoke), deterministisch, keine deaktivierten Tests ohne Issue. | `flutter test` |
| CHK-024 | `dart format`, `flutter analyze`, `flutter test` grün; keine `*.g.dart` im Commit (ADR-0040). | Befehl |

## 6. Definition of Done

| ID | Kriterium | Prüfweg |
|---|---|---|
| CHK-025 | Tool öffnet aus Liste, Suche und Link; Eingaben bleiben nach Neustart. | Smoke/Integration |
| CHK-026 | Server-Schema vorhanden oder Tool ist `omitted` (404, kein 501). | `schema_test.dart` |
| CHK-027 | Übersetzungsfallback und Fehlerfall getestet. | `flutter test` |
| CHK-028 | Keine Produktionsänderung außerhalb des Tool-Ordners und der generierten Dateien (einschließlich des Asset-Blocks der `pubspec.yaml`); Tests/Harness dürfen außerhalb liegen. | `git diff`, Review |

## 7. Build-Pipeline

| ID | Prüfung | Prüfweg |
|---|---|---|
| CHK-029 | Pipeline ist im Repository versioniert und für PR/Main/Tag aktiv. | Review, Pipeline-Lauf |
| CHK-030 | `dart run tool/gen.dart --check` läuft und ist grün. | Pipeline-Lauf |
| CHK-031 | Format, Analyse, Kern-/Server-Tests und App-Smoke-Tests sind grün. | Pipeline-Lauf |
| CHK-032 | Web, Server-Binary und Android werden gebaut; Release-Tag erzeugt Artefakte. | Pipeline-Lauf |
| CHK-033 | Das Prototyp baut dieselben Stages in seiner eigenen Pipeline. | Mini-CI-Lauf |

## 8. Migration und async

| ID | Prüfung | Prüfweg |
|---|---|---|
| CHK-034 | Geteilte Logik ist vor der Migration nach `_common`/`core/domain` extrahiert; keine Cross-Tool-Importe. | `imports_test.dart` |
| CHK-035 | ENTFALLEN (siehe CHK-043): kein `Stream<JobEvent>`-Pflichtweg. | – |
| CHK-036 | Unterseiten sind als `subRoutes` deklariert und über `/tool/<id>/<subpath>` erreichbar. | `router_test.dart` |
| CHK-037 | ENTFALLEN (siehe CHK-042): keine Ausnahmenliste „≤ 15“. | – |
| CHK-038 | Jeder neue Fachbegriff (z. B. Wasm, Isolate, `deferred`, ARB, TTL) hat einen Eintrag in [`handbuch/src/95-glossar.md`](../handbuch/src/95-glossar.md). | Review |
| CHK-039 | Jedes Mermaid-Diagramm hat ein eingechecktes SVG, dessen Hash-Marker zur Quelle passt (`handbuch/tool/check.dart`). | `--check` |
| CHK-040 | Neue `ToolOutput`-/`ToolBody`-Variante: UI, Server-JSON, Tests und Handbuch angepasst; `switch` ohne `default`. | Review, `contract_test.dart` |
| CHK-041 | Handbuch: jede Quelldatei hat eine gerade Zahl von Code-Fences, kein HTML enthält `@@BLOCK`, jedes Diagramm ist als SVG eingebunden. | `handbuch/tool/check.py` |

## 9. R6 Schritt 3 (ADR-0044 bis ADR-0049)

| ID | Regel | Prüfweg |
|---|---|---|
| CHK-042 | `CustomBody`: `kind` gesetzt, `values` tragen den ganzen Zustand, Snapshot- und Vorschau-Test vorhanden (BODY-001–006); die Zahl ist ein Richtwert, keine Grenze (BODY-007). | `custom_snapshot_test.dart`, Review |
| CHK-043 | Lauf: Tool kann `ctx.checkpoint()` rufen, wenn es ≥ 100 ms dauern kann; Sync-Blockade ≥ 500 ms ist `async` (RUN-008/009); `runMode: manual` nur als Hinweis für bekannte langsame Tools. | Review |
| CHK-044 | Tool-zu-Tool: Ziele stehen in `opensTools`, keine Importe zwischen Tools, Binärdaten als `AssetRef` (NAV-023/029). | `gen.dart --check`, Review |
| CHK-045 | Ausgabe: `copy` ist exakt; `display` nur wo gerundet/formatiert; `CustomOutput.data` ist JSON-serialisierbar (OUT-001–008). | `output_copy_property_test.dart`, Review |
| CHK-046 | Datei/Bild: Eingabe als `FileFieldKind` mit `maxBytes` (und Filter nur als Hilfe), Ausgabe ohne Textform als `BinaryOutput`; Weitergabe nur über `OpenToolAction.values` mit `FileValue`; keine Bytes in Definition, Modell-JSON oder Link; Teilergebnisse nur über `ctx.partial`, in vernünftiger Häufigkeit (TOOL-054–057, OUT-010–012, NAV-035–038, RUN-031). | `files_test.dart`, Review |
