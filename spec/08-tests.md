# 08 · Tests

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: Q2, Q3, Q5

## 0. Leitlinie

Tests sind **fallgetrieben**: Eingabe und Erwartung stehen nebeneinander, jeder Fall ist ein eigener
`test`/`testWidgets`. Die Tabellen sind typisiert (TEST-026). Bestehende `Map`-Tabellen müssen nicht
umgebaut werden; sie werden bei Gelegenheit umgestellt.

## 1. Ebenen

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-001 | Es MÜSSEN vier Ebenen existieren: Kern-Unit, Contract, Widget/Smoke, Architektur/Integration. | Q2, ADR-0009 | Review |
| TEST-002 | Jedes Tool MUSS einen Logiktest und mindestens eine Beispieleingabe (`examples`) haben; der GUI-Smoke läuft generisch über die Registry. | Q2 | `coverage_test.dart` |
| TEST-003 | Kern-Tests MÜSSEN mit `package:test` laufen und dürfen kein Flutter importieren. | Q3 | `imports_test.dart` |
| TEST-004 | Contract-Tests MÜSSEN dieselbe Eingabe gegen Kern, UI-Harnisch und REST prüfen. | Q2, P2 | `contract_test.dart` |

## 2. UI-Harnisch

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-005 | UI-Tests eines Tools MÜSSEN `pumpTool(tester, toolId, values: {...})` aus `test/support/pump.dart` nutzen, Rahmen-Tests `pumpApp`; eigene `MaterialApp`-Setups sind unzulässig. | Q2, D12, ADR-0042 | `field_renderer_test.dart` |
| TEST-006 | Ein generischer Test MUSS **jedes** Tool aus `toolEntries` öffnen und für jedes Feld sein Widget finden (Schlüssel `field.<id>`); ein neues Tool ist damit ohne eigenen Testcode abgedeckt. Logiktests nutzen `runOk`/`runErr` aus `test/support/run_tool.dart` (über `runValues`, inkl. Feldprüfung). | Q2, Q3, ADR-0042 | `field_renderer_test.dart`, `family_coords_test.dart` |
| TEST-007 | Erwartete Fehler MÜSSEN über den Fehlercode geprüft werden (`runErr(...).code`, im UI der übersetzte Text am Feld); Vergleiche auf Exception-Text sind unzulässig. | Q2, D12 | Review |
| TEST-008 | Ein Smoke-Test MUSS öffnen, Beispieleingabe setzen, Ergebnis/Fehler prüfen und auf Überlauf achten. | Q2 | `smoke_test.dart` |

## 3. Determinismus und Daten

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-009 | Der Standardlauf MUSS deterministisch in der Breite 360 dp (compact) und Textskala 1.0 laufen; `pumpTool` nutzt 360 × 1400, damit Tool-Seiten ohne Scrollen bedienbar sind. Die volle Matrix (2 Größen × 1.0/3.0) läuft nur in der CI. | Q2 | `test/support/pump.dart` |
| TEST-010 | Familien MÜSSEN parameterisiert über alle Mitglieder getestet werden. | T4, Q2 | `family_test.dart` |
| TEST-011 | Symboltabellen MÜSSEN auf ladbare ZIPs, Anzahl und Pflichtsymbole getestet werden. | T6 | `symbol_tables_test.dart` |
| TEST-012 | Golden-Tests sind nur für `ui_kit`-Bausteine Pflicht. | Q2 | `golden_test.dart` |

## 4. Struktur und Befehle

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-013 | Im Zielrepository SOLLEN Tool-Tests unter `test/tools/<kategorie>/<tool>/` liegen; der Prototyp legt sie flach in `test/` (wenige Tools, generischer Test je Tool, TEST-006). | Q2 | Review |
| TEST-014 | Ein Test darf nicht ohne Issue-Referenz deaktiviert werden. | Q2 | Review |
| TEST-015 | Vor jedem Merge MÜSSEN `dart format -l 120`, `dart analyze`/`flutter analyze` und `dart test`/`flutter test` grün sein. | Q3 | Befehl |
| TEST-016 | Architekturtests MÜSSEN Importregeln, Klassenlisten, Generat-Drift, Assets und `.gitignore` prüfen. | Q1, Q4 | `architecture_test.dart` |
| TEST-017 | Der generische Smoke-Test MUSS alle Tools über `examples` öffnen und Ergebnis/Fehler prüfen; Einzeltests ergänzen nur Sonderfälle. | Q2 | `smoke_test.dart` |
| TEST-018 | Jede Testdatei MUSS auf `_test.dart` enden und von `dart test`/`flutter test` gefunden werden. | Q3 | `test_layout_test.dart` |
| TEST-019 | ENTFALLEN (siehe TEST-031): Lauf-Tests statt Job-Stream-Tests. | Q2, ADR-0044 | – |
| TEST-020 | UI-Tests MÜSSEN auf Englisch laufen; Logiktests MÜSSEN ohne Localizations/Locale auskommen. | Q2/Q3, ADR-0032 | `test_env_test.dart` |
| TEST-021 | ENTFALLEN (siehe TEST-031): kein `runJob`. | Q2, ADR-0044 | – |
| TEST-022 | ENTFALLEN (siehe TEST-032): `FakeRunController`. | Q2, ADR-0044 | – |
| TEST-023 | ENTFALLEN (siehe TEST-033): `GcwRunArea`. | Q2, ADR-0044 | – |
| TEST-024 | ENTFALLEN (siehe TEST-034): Server-Lauf-Tests. | P2, ADR-0044 | – |
| TEST-025 | ENTFALLEN (siehe TEST-035): Isolate-Adapter ist optional. | Q2, ADR-0044 | – |
| TEST-026 | **Neue oder inhaltlich geänderte** Falltabellen MÜSSEN typisiert sein (Record oder Klasse). Bestehende `Map`-Tabellen dürfen unverändert bleiben und werden nur bei Gelegenheit umgestellt; ein Massenumbau ist nicht gefordert. | Q3 | Review |
| TEST-027 | Jeder Tabelleneintrag MUSS ein eigener `test(...)`/`testWidgets(...)` sein; ein einzelner Test mit interner Schleife über alle Fälle ist unzulässig. | Q3 | `test_layout_test.dart` |
| TEST-028 | Der Testname MUSS Fall und Erwartung knapp nennen (z. B. `A+B -> 23`), nicht die ganze Eingabe serialisieren. | Q3 | Review |
| TEST-029 | Widget-Fälle SOLLEN `testWidgets(..., variant: ValueVariant<T>)` nutzen, damit Flutter je Variante Baum und Zustand zurücksetzt. | Q2 | Review |
| TEST-030 | Falltabellen über ~100 Zeilen SOLLEN als `*_cases.dart` neben dem Test liegen; diese Datei enthält Daten und Hilfsfunktionen, keine `expect`-Aufrufe. | Q3 | Review |

## 5. R6 Schritt 3: Lauf-, Ausgabe- und Tab-Tests (ADR-0044 bis ADR-0049)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-031 | Der `RunController` MUSS mit `fake_async` getestet werden: sync-Wert ohne sichtbaren Zwischenzustand, `runningVisible` nach 500 ms, Abbruch ohne Fortschrittsschritte, genau ein `RunDone`/`RunError`, nur der neueste Lauf schreibt; echte Wartezeiten über 50 ms je Fall sind unzulässig. | Q2, ADR-0044 | `run_controller_test.dart` |
| TEST-032 | Widget-Tests für Läufe MÜSSEN einen `FakeRunController` mit `StreamController<RunEvent>` injizieren; echte Isolates sind im Widget-Test unzulässig. | Q2, ADR-0044 | `run_area_test.dart` |
| TEST-033 | `GcwRunArea` MUSS alle Zustände aus RUN-026 und den Abbruch testen; Goldens nur für `runningVisible` (mit/ohne `total`). | Q2, ADR-0044 | `golden_test.dart` |
| TEST-034 | Server-Lauf-Tests MÜSSEN einen geskripteten Lauf nutzen und `200` (innerhalb `GCW_RUN_SYNC_MS`), `202` → running → done, `DELETE` → cancelled, zweites `DELETE` → 409 prüfen. | P2, ADR-0044 | `api_run_test.dart` |
| TEST-035 | Wird ein Isolate-Adapter gebaut (RUN-010), SOLL er genau einen Integrationstest mit Tag `isolate` haben (Nachtlauf). | Q2, ADR-0044 | `isolate_runner_test.dart` |
| TEST-036 | Kooperativer Abbruch und Timer-Fluss (RUN-007) MÜSSEN auf VM **und** Web (`dart test -p chrome`) getestet werden. | P4, Q2, S-12 | `run_web_test.dart` |
| TEST-037 | Jede `ToolOutput`-Variante MUSS einen Property-Test haben: `copy` ist exakt (Zahl: Rückparsen gleich) und Kopieren liefert `copy`, nicht `display`. | Q1, ADR-0046 | `output_copy_property_test.dart` |
| TEST-038 | Tabs MÜSSEN Stapel (push, pop, Neustart), Lauf läuft beim Push weiter, „Kind in neuem Tab“ und das Lesen alter `v:1`-Sätze testen. | U3, ADR-0048 | `tabs_stack_test.dart` |

## 6. R6 Schritt 6b: Generierte Views (ADR-0051)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| TEST-039 | Der Generator für Views/Maler MUSS mit **erfundenen** Tool-Ordnern im Speicher getestet werden (kein Schreiben ins Projekt): ein neues Tool fügt nur seine `deferred`-Importe und IDs hinzu, falsche Tiefe/Ordner/Body/Einstiegsfunktion werden gemeldet, die Ausgabe ist reihenfolgestabil. | T1, Q3, ADR-0051 | `gcw_core/test/generated_views_test.dart` |
| TEST-040 | Widget-Tests MÜSSEN alle `deferred`-Teile (Views, Maler, Sprachen) **vor** dem ersten `pumpWidget` im echten Ereignis-Loop laden (`tester.runAsync`, Hilfsfunktion `preloadViews` in `test/support/pump.dart`); den Platzhalter prüft ein eigener Test mit steuerbarem Lader (`viewModuleLoader`). Hintergrund: `loadLibrary()` wird von `pumpAndSettle` nicht angetrieben (Flutter 3.50.1, VM-Test, beobachtet). | Q2, ADR-0051 | `custom_views_test.dart`, `test/support/pump.dart` |
| TEST-041 | UI-Tests von Tools mit Dateifeld MÜSSEN den Port `FilePickerPort` durch einen Test-Port (`FakeFilePicker`) ersetzen, der vorgegebene Bytes liefert (`inMemoryServices(filePicker: …)`); ein Test DARF keinen Dateidialog und kein Auswahlpaket brauchen. Logiktests MÜSSEN Dateien als `FileValue` oder Base64-JSON an `runTool` geben. | Q2, Q3, ADR-0052 | `files_app_test.dart`, `files_test.dart` |
