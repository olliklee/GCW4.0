# 18 · Architekturqualität (Clean Architecture, SOLID)

Status: Entwurf (Runde 6.4) · Datum: 2026-12-01 · Betrifft: alle (Leitplanken 5.8)

Diese Regeln machen die Qualitätsziele prüfbar. Erklärt werden sie im Handbuchkapitel
[`70-architektur-qualitaet.md`](../handbuch/src/16-architektur-qualitaet.md); hier stehen nur die Pflichten.

## 1. Schichten und Abhängigkeiten

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| ARCH-001 | Abhängigkeiten MÜSSEN nur nach innen zeigen: `gcw_app`/`gcw_server` → `gcw_core`; der Kern kennt weder App noch Server. | ARC-001, ADR-0002 | `architecture_test.dart` |
| ARCH-002 | Der Kern DARF NICHT `package:flutter`, `dart:ui`, `material_ui` oder App-/Server-Pakete importieren. | P2, Q3 | `architecture_test.dart` |
| ARCH-003 | Der Server DARF NICHT von der App oder Flutter abhängen. | P2 | `architecture_test.dart` |
| ARCH-004 | Ein neues Tool MUSS ohne Änderung an App, Server oder zentralen Listen nutzbar sein (Generator). | T1, T2 | `generated_test.dart` |

## 2. Ports und Adapter

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| ARCH-005 | Jede I/O-Fähigkeit (Assets, Speicher, Dateien, Standort, Audio, Karte) MUSS im Kern als **schmale Schnittstelle** (Port) definiert sein. | 5.8, Q4 | Review |
| ARCH-006 | Die Umsetzung (Adapter) liegt in `gcw_app`/`gcw_server`; der Kern importiert keine Plattform-API. | Q4, P2 | `imports_test.dart` |
| ARCH-007 | Die Verdrahtung MUSS in **einer Composition Root** (`main.dart`/Server-Start) erfolgen; Widgets erzeugen keine Stores/Clients. | 5.8 | Review, `services_test.dart` |

## 3. SOLID

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| ARCH-008 | **SRP:** Jede Datei hat eine Verantwortung; eine Tool-Seite MUSS nur zusammensetzen, nicht Feldarten, Job und Verlauf selbst implementieren. | 5.8 | Review |
| ARCH-009 | **OCP:** Neue Tools, Formate, Folgen, Decoder und Symboltabellen MÜSSEN per Eintrag entstehen, nicht per Änderung zentraler Fallunterscheidungen. | T1, T4, ADR-0036 | `forbidden_api_test.dart` |
| ARCH-010 | **LSP:** Jede Implementierung eines Ports MUSS den Vertrag einhalten (gleiche Fehler, gleiche Semantik); Abweichungen sind Vertragsfehler. | 5.8 | Contract-Tests |
| ARCH-011 | **ISP:** Schnittstellen bleiben klein (typisch ≤ 5 Methoden); Sammel-Interfaces sind unzulässig. | 5.8 | Review |
| ARCH-012 | **DIP:** Fachliche Logik und Widgets hängen von Abstraktionen ab, nicht von konkreten Stores, Plugins oder Uhren. | 5.8 | Review, `services_test.dart` |

## 4. Nachvollziehbarkeit

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| ARCH-013 | Uhr, Zufall und ID-Erzeugung MÜSSEN injizierbar sein; `DateTime.now()`/`Random()` in Widgets oder Fachlogik sind unzulässig. | Testbarkeit | Review, `services_test.dart` |
| ARCH-014 | Jede neue Variante eines zentralen Typs (`ToolOutput`, `ToolBody`) MUSS die Checkliste CHK-040 durchlaufen. | Q3 | Review |
| ARCH-015 | Ein `switch` über `sealed` Typen MUSS ohne `default`/`_` auskommen. | Z2 | `dart analyze` |
| ARCH-016 | Für jedes Architekturkonzept (Schichten, Ports, SOLID, Erweiterungspunkte, Jobs) MUSS das Handbuch ein Beispiel **und** ein Diagramm enthalten. | AGENTS 7.4 | Review |

## 5. Änderungsimpact

| Änderung | erwarteter Impact |
|---|---|
| Theme/Sprache/Schriftgröße | nur App-Rahmen/Tokens |
| neues Tool | nur Tool-Ordner + generierte Dateien |
| neues Koordinatenformat / neue Folge / neuer Decoder | ein Eintrag |
| neue `ToolOutput`-Variante | Kern, UI, Server-JSON, Tests, Handbuch (bewusst breit) |
| neue `ToolBody`-Variante | Kern, UI-Renderer, Tests (bewusst breit) |
| neuer Server-Endpunkt | Server + Spec + Tests |

Ein Impact außerhalb dieser Spalten ist im PR zu begründen (Architektur-Review).

## 6. R6 Schritt 6: Architekturtests (Vorschlag, im Prototyp umgesetzt)
Alle Regeln sind reine Dateiscans mit `dart:io` (keine Zusatzpakete). Der Wächter liegt in
`gcw_core/test/architecture_rules_test.dart`, der Scanner in `gcw_core/test/support/arch_scan.dart`; er liest `lib/` und `pubspec.yaml` aller drei Pakete.
Jede Meldung nennt Regel-ID und Datei (`[ARCH-018] gcw_app/lib/x.dart:3: …`).
| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| ARCH-017 | `gcw_core/lib/**` DARF nur `dart:async`, `dart:convert`, `dart:math`, `dart:typed_data`, `dart:collection`, relative Pfade und `package:gcw_core/` importieren; `package:flutter*`, `dart:ui`, `dart:io`, `dart:html`, `dart:mirrors` und jedes fremde Paket sind unzulässig. `gcw_core/pubspec.yaml` DARF unter `dependencies:` nichts führen. | ARCH-002, ARC-002, ARC-032, ADR-0002 | `architecture_rules_test.dart` (Importgrenzen), `architecture_test.dart` |
| ARCH-018 | `gcw_app/lib` und `gcw_server/lib` MÜSSEN den Kern nur über `package:gcw_core/gcw_core.dart` importieren (Server zusätzlich `all_tools.dart`); `package:gcw_core/src/…`, `…/tools/…` und `*.g.dart` sind unzulässig. | ARC-030, ARC-031, ADR-0003 | `architecture_rules_test.dart` (Importgrenzen) |
| ARCH-019 | `gcw_server/lib` DARF nur `dart:async`, `dart:convert`, `dart:io`, `dart:isolate`, `dart:math`, `dart:typed_data`, `dart:collection` und `package:gcw_core` importieren (`dart:isolate` seit ADR-0053: Tool-Läufe im Isolate, BUILD-031; im Kern bleibt es nach ARCH-017 verboten); `gcw_server/pubspec.yaml` DARF unter `dependencies:` nur `gcw_core` führen. | ARCH-003, ARC-033 | `architecture_rules_test.dart` (Importgrenzen) |
| ARCH-020 | Jeder Tool-Ordner `gcw_core/lib/tools/<kategorie>/<tool>/` MUSS `definition.dart`, `model.dart`, `run.dart` und `l10n/en.arb` enthalten, darf nur die Unterordner `l10n/`, `assets/`, `contrib/`, `logic/` haben und MUSS `snake_case` heißen; `<kategorie>/_common/` enthält weder `definition.dart` noch `run.dart`; lose Dateien in `<kategorie>/` sind unzulässig. Ordnername = `id`, Kategorie-Ordner = `category` der Definition. | TOOL-001, TOOL-003, ADR-0003 | `architecture_rules_test.dart` (Tool-Ordner-Vertrag) |
| ARCH-021 | Eine Datei in einem Tool-Ordner DARF kein anderes Tool importieren; `_common` nur aus der eigenen Kategorie. `opensTools` nennt nur IDs vorhandener Tools. | ARC-008, ARC-027, TOOL-051 | `architecture_rules_test.dart` (kein Tool importiert ein Tool) |
| ARCH-022 | Außerhalb von `gcw_core/lib/tools/` DÜRFEN nur generierte `*.g.dart` Tool-Ordner importieren; keine handgeschriebene Datei hängt von allen oder einzelnen Tools ab. Die Zahl der Einträge in `toolEntries` MUSS der Zahl der `run.dart` entsprechen. | T2, TOOL-008, ADR-0003 | `architecture_rules_test.dart` (zentrale Datei) |
| ARCH-023 | Ein externes Paket in `gcw_app` (nicht `flutter`, `material_ui`, `gcw_*`) DARF nur in den Dateien der Wrapper-Tabelle (`appWrappers` im Test) importiert werden; jede Abhängigkeit unter `dependencies:` MUSS dort eingetragen sein. | DEP-007, DEP-008, DEP-009, ADR-0011 | `architecture_rules_test.dart` (Wrapper) |
| ARCH-024 | Textschlüssel MÜSSEN statische Literale sein (`'tool.' + id`, `'tool.$id'`, `'error_$code'` sind unzulässig; Widget-Schlüssel `ValueKey(...)` ausgenommen). Jeder Schlüssel in `definition.dart`/`members_data.dart` MUSS in `englishTexts` stehen; `de` DARF keinen unbekannten Schlüssel enthalten und deckt im Prototyp `en` vollständig ab. | L10N-002, L10N-025, TOOL-016 | `architecture_rules_test.dart` (Textschlüssel) |
| ARCH-025 | Der Importgraph (`import` und `export`, alle Pakete) MUSS zyklenfrei sein. | ARC-009 | `architecture_rules_test.dart` (Zyklen) |
| ARCH-026 | Tool-, Feld-, Mitglieds- und Gruppen-IDs MÜSSEN `snake_case` sein (Gruppe: `group.<snake_case>`), Tool-IDs global, Feld- und Mitglieds-IDs je Tool eindeutig. | TOOL-003, TOOL-004, STATE-001 | `architecture_rules_test.dart` (IDs) |
| ARCH-027 | `codec: true` in `definition.dart` gilt genau dann, wenn `run.dart` von `CodecTool` erbt (Quelltext **und** Laufzeit). | TOOL-006, T5 | `architecture_rules_test.dart` (Tool-Art) |
| ARCH-028 | Die generierten Dateien MÜSSEN aktuell sein: `dart run tool/gen.dart --check` endet mit Exit-Code 0. | ARC-010, TOOL-009, L10N-023 | `architecture_rules_test.dart` (generierte Dateien) |
| ARCH-029 | In `lib/` DÜRFEN weder `print(` noch `dart:mirrors` vorkommen, in Kern und Server zusätzlich weder `dynamic` noch `debugPrint`. | ARC-022, Q1 | `architecture_rules_test.dart` (verbotene APIs), `forbidden_api_test.dart` |
| ARCH-030 | Das OpenAPI-Dokument MUSS für jedes Tool mit `server: exposed` den Pfad `/tools/<id>` enthalten und für `omitted` keinen. | TOOL-007, P2 | `gcw_server/test/architecture_test.dart` |
| ARCH-031 | Ein echter, nicht sofort behebbarer Verstoß MUSS als `ArchException(regel, datei, datum, grund)` in `archExceptions` (`arch_scan.dart`) stehen; ein Eintrag, der nichts mehr ausnimmt, MUSS entfernt werden (Test bricht). Regeln werden nicht abgeschwächt. | ARC-024 | `architecture_rules_test.dart` (Ausnahmen) |
| ARCH-032 | Jede Scanner-Regel ARCH-017 bis ARCH-030 MUSS einen Selbsttest auf einem Beispielstring haben, der einen Verstoß meldet; der Scanner MUSS außerdem prüfen, dass er Dateien aller drei Pakete sieht. | Q3 | `architecture_rules_test.dart` (Selbsttests) |
| ARCH-033 | `gcw_app/lib/tools/<kategorie>/<id>/{view,painter}.dart` DÜRFEN nur von der generierten `gcw_app/lib/tools/generated/custom_views.g.dart` importiert werden, und dort **nur** mit `deferred as`; Dateien im selben Tool-Ordner dürfen sich gegenseitig importieren. [R6-S6b] | NAV-016, NAV-034, P4, ADR-0051 | `architecture_rules_test.dart` (ARCH-033, mit Selbsttest) |
| ARCH-034 | Keine handgeschriebene Datei in `lib/` (außerhalb `lib/tools/` und `*.g.dart`) DARF zwei oder mehr Tool-IDs aus `customViewIds`/`symbolPainterIds` als Zeichenketten enthalten (Handregistrierung). [R6-S6b] | T2, BODY-012, ADR-0051 | `architecture_rules_test.dart` (ARCH-034, mit Selbsttest) |
| ARCH-035 | Jede `view.dart`/`painter.dart` unter `gcw_app/lib/tools/` MUSS genau zwei Ebenen tief liegen, einen Kern-Ordner gleicher Kategorie/ID haben, dessen Definition `CustomBody` (View) bzw. `SymbolTableBody` (Maler) nutzt, und `createView()` bzw. `createPainter()` anbieten. Der Generator bricht sonst ab. [R6-S6b] | BODY-012, BODY-014, ADR-0051 | `gen.dart` (Abbruch), `architecture_rules_test.dart` (ARCH-035), `generated_views_test.dart` |

Nicht konform / konform (ARCH-018):
```dart
import 'package:gcw_core/src/tool.dart';   // NICHT KONFORM
import 'package:gcw_core/gcw_core.dart';    // KONFORM
```
## 7. Prüfabdeckung (Inventar, Stand 2026-12-08, Prototyp)
Nur Regeln mit Prüfweg „Test“; Review-Regeln sind nicht aufgeführt. „teil“ = nur ein Teil der Regel wird geprüft.
| Regel | Test heute | Lücke |
|---|---|---|
| ARCH-001/002, ARC-002/004 | `architecture_test.dart` (Kern ohne flutter, dart:ui, dart:io, App, Server), jetzt ARCH-017 | geschlossen |
| ARCH-003 | server `architecture_test.dart`, jetzt ARCH-019 | geschlossen |
| ARC-008, ARC-027 | `architecture_test.dart` (alte Fassung ohne Selbsttest, `_common` kategorieübergreifend erlaubt) | ersetzt durch ARCH-021 |
| ARC-009 Zyklen | – | ARCH-025 |
| ARC-010, L10N-023 | nur Befehl `gen.dart --check` | ARCH-028 |
| ARC-022 | `forbidden_api_test.dart` (nur Job-Namen), Lint | `print`/`dynamic`/Mirrors: ARCH-029 |
| ARC-030, ARC-031, TOOL-023 | `architecture_test.dart` | unverändert, teil: nur `src/`/`gcw_app`; ARCH-018 ergänzt `gcw_server` und `tools/` |
| TOOL-001 | `registry_coverage_test.dart` (zählt `run.dart`) | Pflichtdateien, id/Ordner: ARCH-020 |
| TOOL-003 | `registry_coverage_test.dart` (eindeutig) | `snake_case`, Feld-/Mitglieds-/Gruppen-IDs: ARCH-026 |
| TOOL-006 | UI-/Server-Tests indirekt | Definition ↔ Tool-Art: ARCH-027 |
| TOOL-007 | `api_test.dart` (ein Tool) | alle Tools: ARCH-030 |
| TOOL-008, ARCH-004 | `registry_coverage_test.dart`, `members_consistency_test.dart` | geschlossen, ARCH-022 ergänzt Handimporte |
| L10N-002 | – | ARCH-024 |
| L10N-007/025 | Generator | `en`-Schlüssel der Definitionen und `de ⊆ en`: ARCH-024 |
| DEP-007–009, DEP-012 | – | Wrapper-Tabelle: ARCH-023; `pubspec.lock`-Klassenlisten (DEP-012) weiter offen |
| DEP-003/014/015 | – | `pubspec_test.dart` fehlt weiter (nur `dependencies:`-Namen: ARCH-017/019/023) |
| ARC-012–014, L10N-021 | – | offen: Prototyp hat keinen `platform/`-Ordner; Zielrepo braucht `imports_test.dart` |
| NAV-016, BODY-005 (Views deferred, generiert) [R6-S6b] | – (handgeschriebene Map) | ARCH-033/034/035, `generated_views_test.dart`, Web-Build (Teildateien) |
