# Übergabe an die nächste AI-Sitzung

Status: Stand 2026-12-01 · Gilt für `<projektpfad>/refactoring/arc/`

Diese Datei ist der Einstieg für eine andere AI. Sie ersetzt **nicht** `AGENTS.md`; die Regeln dort
gelten vollständig. Hier steht nur, was du wissen musst, um ohne Rückfragen weiterzuarbeiten.

## 0. Stand Review R6 (zuerst lesen)

**Regel (Maintainer, 2026-12-02): Alle neuen Stände für AIs stehen nur in dieser Datei.** Keine zweite Stand-, Status- oder
Übergabedatei anlegen. `README.md` verweist nur hierher; [`umsetzungsplan.md`](umsetzungsplan.md) enthält den Plan, keinen Stand.
Wer einen Schritt abschließt, ergänzt **hier** die Tabelle, die Ergebnisse und die offenen Punkte.

### 0.0 Cross-Check durch die Vor-AI (2026-12-08, nur prüfend, nichts geändert)

**Lauf (Flutter 3.50, Windows):** Setup (`tool/setup.ps1`) ok, Generator `--check` ok (13 Tools, 209 Texte). Server 50 Tests grün,
App 191 grün, `dart analyze` Kern/Server sauber. Builds: Web (normal, gold) ok, Android-Debug-APK normal/gold/nightly ok
(gebaut, nicht auf Gerät). Server live: `/health` 200, `/openapi.json` 200, ROT-13 200 (`sections`), Division/0 422,
Koordinate 200, `slow_counter` 200 (synchron unter `GCW_RUN_SYNC_MS`), `flag_lookup` 404 (`omitted`), unbekannt 404. iOS nicht prüfbar.

**Befund (wichtig):** Im Arbeitsordner liegen fünf **ungetrackte Altdateien** aus der Zeit vor R6, die im Commit `R6` gelöscht sind,
aber auf der Platte wieder auftauchten (Zeitstempel 2026-12-08 10:40, vermutlich IDE-/Lokalhistorie):
`gcw_core/lib/src/job.dart`, `gcw_core/lib/src/secrets.dart`, `gcw_app/lib/src/job_controller.dart`, `gcw_app/lib/src/job_area.dart`,
`gcw_app/lib/src/secret_store.dart`. Mit ihnen schlagen 2 Kern-Tests fehl (RUN-002 `forbidden_api_test`, ARCH-023 Wrapper) und
`flutter analyze` meldet 18 Fehler. **Ohne sie** (testweise verschoben, danach zurückgelegt): Kern 266 grün, App-Analyse sauber.
Ein frischer Clone von GitHub ist also grün. **Empfehlung:** die fünf Dateien löschen (`git status` zeigt sie als `??`); nicht von mir
gelöscht, weil nicht von mir angelegt. Dasselbe Muster zeigen weitere `??`-Einträge (u. a. alte `handbuch/html/*.html` mit den
Nummern vor der Umnummerierung, `proto-tabs-page*.png`, `.gitignore` in `refactoring/arc/`): vor dem Aufräumen mit `git status` gegen
den Commit `R6` abgleichen; nur `.gitignore` ist gewollt (vom Maintainer angefordert, noch nicht eingecheckt).

**Architektur, Richtung (Plausibilität, nicht Vollprüfung):** stimmt.
- ADR-0044 (ein `run`-Vertrag, `FutureOr`/`Stream`, Fortschritt erst nach 500 ms, bestimmt/unbestimmt, kooperativer Abbruch über
  `checkpoint()`, Lauf gehört dem Tab) beantwortet R6-2/3/10/17 sauber und entfernt die Art-Trennung Calc/Job, die ich selbst als
  Schwäche gemeldet hatte (R5 B-06). Grenze bleibt: synchroner Code ohne `checkpoint()` ist in der App nicht unterbrechbar (Isolate nur
  im Server, ADR-0053); das ist ehrlich dokumentiert und vertretbar.
- ADR-0045 (Ordner pro Tool bleibt im Kern, GUI als Daten; eigene Views gespiegelt in der App, V5-Pakete erst nach Spike S-14) ist
  die ehrliche Antwort auf R6-8: Kern flutterfrei für den Server hat Vorrang. Kostenpunkt: Tools mit eigener View haben zwei Orte.
- ADR-0046 (`display`/`copy`), ADR-0047 (`CustomBody input/output/full`, `SymbolTableBody` mit Hooks), ADR-0048 (Frame-Stapel je Tab,
  `opensTools` statisch geprüft), ADR-0049 (Tabs-Sheet), ADR-0050 (eine Persistenz über `SharedPreferencesWithCache`),
  ADR-0051 (generierte, deferred Views), ADR-0053 (Server-Isolate) sind in sich schlüssig und halten die Abhängigkeitsregel.
- Zu beobachten: Anzahl Konzepte und ADRs (53) wächst weiter; für Neueinsteiger braucht es einen kurzen Pflicht-Lesepfad (≤ 6 ADRs).

**Tests, Sinnhaftigkeit:** gut. Es gibt je Konzept Verhaltenstests (Lauf: Controller, Checkpoint, Timeout, Teilergebnis, Auto/Manuell;
Tabs: Stapel, Sheet, Neustart; Tool→Tool; Dateien; Symboltabellen; Persistenz-Migration; Server inkl. Isolate-Abbruch und
Body-Grenze) und eine eigene Architektur-Testsuite mit Selbsttests (`architecture_rules_test`, `arch_scan`). Lücken (bekannt, siehe
oben): kein echter Web-Testlauf (TEST-036), keine Gerätetests, Persistenz nur gegen die Mock-Plattform (Q-32).

**Nächster Schritt:** die fünf Altdateien entfernen, dann weiter nach dem bestehenden Plan (HTML-Bau, offene Fragen in 0.6).

**Nachtrag 2026-12-08 (Vor-AI, nach Maintainer-Freigabe):**
- Die fünf Altdateien sind gelöscht (nirgends referenziert). Kern 266 → **267**, Server 50, App 191 grün, Analyse sauber.
- **Lücke im Lauf-Vertrag geschlossen:** `CodecTool.encode/decode` waren synchron und ohne `ctx`, also konnte ein Codec nicht lange
  laufen (Widerspruch zu R6-3/ADR-0044). Jetzt `FutureOr<Result<ToolOutput>> encode(M model, RunContext ctx)` (ebenso `decode`),
  `ToolEntry.runValues` wartet darauf; ROT-13 und Base64 angepasst. Neuer Test „Codec: langsame Richtung wird sichtbar und ist
  abbrechbar“ in `gcw_core/test/run_controller_test.dart`. Signaturen in Handbuch 07, 12, 20, 85 nachgezogen.
- **Pflicht-Lesepfad:** `adr/README.md` §2a (ADR-0002, 0042, 0044, 0045, 0047, 0048), Anforderung in `anforderungen.md` §13,
  Erklärung in Handbuch Kapitel 00 §4.0.
- **Handbuch-Prüfung (build.py ok, check.py/check_html.py nicht ok):**
  (a) Im Arbeitsordner liegen ~200 **ungetrackte Altdateien** der früheren Umnummerierung (`handbuch/src/01-konzepte.md` …
  `91-dart-flutter-referenz.md`, dazu `handbuch/html/<neue Nummern>.html`, `diagrams/*.svg`, `proto-tabs-page*.png`). Sie stehen nicht in
  `nav.json`, verfälschen aber `check.py`/`check_html.py` und führen leicht zum Bearbeiten der falschen Datei. **Gültig sind die
  getrackten Dateien mit den alten Nummern** (Commit R6). Löschen war mir per Werkzeugregel nicht erlaubt → Maintainer.
  (b) ~70 Links zeigen auf UI-Spec-Dateien, die es in `refactoring/ui/doc/spec/` dieses Arbeitsordners **nicht** gibt
  (`02-framework.md`, `01-grundlagen.md`, `04-tool-abdeckung.md`, `00-plan-und-entscheidungen.md`, `05-zustand-und-verlauf.md`,
  `03-objektkatalog.md`, `06-fehlerbehandlung.md`, `07-gui-tests.md`; vorhanden sind die alten Namen `05-app-rahmen.md` usw.).
  Entscheidung Maintainer offen: neue UI-Spec einspielen oder Links auf die alten Namen zurückbilden.
  **Erledigt:** Die Dateinamen gab es nirgends (weder in `ui/` noch in `arc/`), die Links waren also falsch. 269 Links in getrackten
  `.md` auf den vorhandenen Namen zurückgesetzt, je Link aus dem Stand vor R6 (Commit `74bf803`, gleicher Linktext und Anker).
  Danach 0 tote UI-Spec-Links (eine Fundstelle in `handbuch/autoren-brief.md` ist ein Syntaxbeispiel in Backticks).
  Zu (a): Die getrackten Dateien sind die neueren (z. B. `07-ui-tool-seite.md` 2026-12-08 mit R6-Inhalt, das ungetrackte
  `13-ui-tool-seite.md` 2026-12-02 ohne). Die R6-AI hat von `origin/main` vor der Umnummerierung weitergearbeitet; die Umnummerierung
  ist dadurch verloren, der Inhalt nicht. Empfehlung: ungetrackte Altdateien löschen, Umnummerierung später mechanisch wiederholen.
  **Erledigt (Maintainer-Freigabe):** 199 ungetrackte Altdateien unter `handbuch/` gelöscht (37 `src`, 160 `html`, 2 Bilder). Danach
  `build.py` ok, `check.py` ok, `check_html.py` ok: keine toten Links, keine kaputten Tabellen. Einziger ungetrackter Rest:
  `.gitignore` (gewollt). Offen: Umnummerierung der Kapitel (optional).
  **Erledigt:** Code-Ausschnitte und Texte mit der entfernten `src/job.dart` und dem alten `RunContext`-Konstruktor (`pause`/`_noop`)
  korrigiert (Handbuch 10, 12, 16, 20, 22, 24, 96; ADR-0046 als „vor dieser Entscheidung“ markiert): Importe jetzt `output.dart` bzw.
  `run_contract.dart`, Ausschnitt `RunContext` wie im Code. Handbuch neu gebaut, `check.py`/`check_html.py` ok.
  (c) Einige Code-Ausschnitte nennen noch `src/job.dart` (heute `output.dart`/`run_contract.dart`), keine Links, nicht angefasst.
  **Erledigt (Abgleich Schnipsel ↔ Prototyp, Option B):** Wegwerf-Scan über 305 Dart-Blöcke mit Pfadkommentar: 151 identisch,
  ~45 bewusst gekürzt (≥ 80 %), 27 auf nicht existierende Dateien (fast alle fiktive HowTo-Beispiele, belassen), ~25 vor R6 veraltet.
  Die veralteten aus dem echten Code nachgezogen: `AppDestination` mit `menu` und `lastUsed`/`infoOf` (02, 05, 35, 96),
  `_job` → `_session.controller.state`/`GcwRunArea`/`dispose` (05, 07, 30, 40, 55, 96), `HistoryStore.add` ohne `_maxEntries` (07),
  Tab-Record `v:2` mit `frames` und `_readRecord` (08, 30, 96, JSON-Beispiel in 30), `PrefsKeyValueStore` mit
  `SharedPreferencesWithCache` (10, 30, 75), `_check(…, catalogs)` (13), `ClipboardStore.add` mit `_cache` und `copyResultText` (31),
  `formatNumber` → `displayNumber` in `output.dart` (07). Veraltete Zeilennummern in Schnipsel-Köpfen entfernt (09, 16, 55).
  Offen (bewusst): fiktive HowTo-Dateien sind nicht als „nicht im Prototyp“ markiert. Build/check/check_html ok.
  **Erledigt (Links):** Repo-Wurzel von `GCW4.0` ist `arc/`. 1091 GitHub-Links in 77 getrackten Dateien von
  `…/blob/main/refactoring/arc/<Pfad>` auf `…/blob/main/<Pfad>` gekürzt (alle 1092 Ziele existieren lokal). `build.py` leitet Links auf
  `../../../ui/doc/spec/*.md` (außerhalb des Repos, lokal = `C:/workspace/...`) jetzt auf die eingebettete Kopie `html/ui/spec-*.html`
  um (auch `ai/ENTSCHEIDUNGEN.md`). `autoren-brief.md` Zeile 24 (falsche Tiefe) und Crowdin-Link (jetzt Codeberg, Branch `4.0.0`)
  korrigiert. Gebautes HTML: 15.579 Links, keine toten, keine absoluten. **Offen:** In den Markdown-Quellen bleiben die
  UI-Spec-Links relativ (`../../../ui/…`); auf GitHub laufen sie ins Leere, solange `refactoring/ui/` nicht im Repo liegt.

Status: **Schritte 0, 1, 1b, 2 und 3 erledigt (3 als Vorschlag, wartet auf Bestätigung der Fragen in 0.6). Schritt 4 (Kern im Prototyp) ist der nächste.** Datum: 2026-12-07.

**Schritt 4a erledigt (ADR-0044, ADR-0046 im Kern):** analyze sauber; Kern 164, Server 25, App 80 Tests grün. Neu: `gcw_core/lib/src/{run_contract,output}.dart` (`job.dart` entfällt; Datei heißt nicht `run.dart`, weil `registry_coverage_test` alle `/run.dart` zählt), `RunEvent`/`RunContext`/`RunController`/`ToolSession`/`shouldSwitchToManual`, `ToolOutput.copy/display`, `CustomOutput`. Abweichungen: (1) `RunContext.cancel()` ist öffentlich (nur Host), RUN-006 nennt es nicht; (2) `Tool.run` liefert nur `FutureOr<Result<ToolOutput>>`, kein `Stream<RunEvent>` (A-29), `RunPartial` hat im Tool keinen Erzeuger (nur Controller/Server verarbeiten es); (3) RUN-019 (30-s-Limit, `timeLimit`) noch nicht umgesetzt; (4) Server: `POST /tools/<id>` antwortet 200 oder 202 (RUN-028, `GCW_RUN_SYNC_MS`), `/tools/<id>/jobs` entfällt, `ServerConfig.syncTimeout` ist ohne Wirkung; (5) `TableOutput.copy` nutzt in der Kopfzeile die Textschlüssel (Kern kennt keine Übersetzung); (6) App nur Adapter: `JobController` umhüllt `RunController`, Fortschritt sofort statt ab 500 ms, `GcwJobArea` bleibt bis Schritt 5; Test „Job: Fortschritt und Abbruch“ nutzt `pump()` statt `pump(50 ms)` (Zero-Delay-Timer laufen unter `pump(Dauer)` endlos in der gefälschten Zeit); (7) Web-Test (TEST-036) noch nicht gelaufen; (8) Generator unverändert nötig? Nein, kannte `longRunning` nicht.

**Schritt 4b erledigt (ADR-0048, ADR-0049 Kern):** analyze sauber; Kern 174, Server 25, App 89 Tests grün; Generator `--check` grün. Neu: `gcw_core/lib/src/navigation.dart` (`OpenToolAction`, `ToolFrame`, `TabPreview`, `defaultPreview`, `qrMaxBytes`=1000, `fitsQr`), `ToolDefinition.opensTools`, `Tool.preview`/`Tool.openActions` (neue Regel TOOL-053), `ToolEntry.previewFor`; Generator prüft `opensTools` (`openedToolIds`); Beispiel `alphabet_values` → `rotation_rot13`. App: `TabSnapshot` mit `frames`, `TabsController.push/pop/duplicateTop/previewOf`, Record `v:2` (`v:1` wird gelesen, nur v2 geschrieben), `snapshotTab(frameId, resultPreview)`. Tests: `gcw_core/test/tab_preview_test.dart`, `gcw_app/test/tabs_stack_test.dart`, zwei bestehende Tests lesen `frames[0].values`. Abweichungen: (1) TabsController liegt in `gcw_app` (nicht flutterfrei, wie bisher); (2) `AssetRef` (NAV-029) nicht umgesetzt, `OpenToolAction` ohne `assets`; (3) kein Share-Dialog/QR in der App, `fitsQr` nur im Kern und per Test belegt; (4) UI (Zurück-Taste, Sheet mit Tiefe, Aktionsknopf) und Befüllen von `resultPreview` aus dem Lauf folgen in Schritt 5; (5) Generatortest prüft Parser und alle echten Definitionen, den Fehlerfall habe ich einmal von Hand geprüft (exit 1).

**Schritt 4c erledigt (ADR-0050, RUN-019):** analyze sauber; Kern 178, Server 27, App 102 Tests grün; Generator `--check` grün. Neu/geändert: `prefs_key_value_store.dart` auf `SharedPreferencesWithCache` (Schreibfehler jeder Art → `error_storage_write`/`ErrorKind.io`), `migrateLegacyPrefs` (Paketmigration beim ersten Öffnen, danach Prüfbericht; Löschen alter Schlüssel nur mit `removeLegacy: true` und nur wenn alles angekommen ist, STATE-046); `HistoryStore.add` ohne Voll-Reload (Index-Cache, gibt `void` zurück, `tab_host` hängt den Eintrag selbst vorn an), `ClipboardService` mit Cache; RUN-019: `defaultTimeLimit` 30 s, `ToolDefinition.timeLimit`, `ToolEntry.timeLimit`, `RunController(timeLimit)`/`start(limit:)` → `RunError(limit/time)`, Server nimmt das kleinere von `entry.timeLimit` und `jobTimeout`; `ServerConfig.syncTimeout`/`GCW_TIMEOUT_MS` entfernt (BUILD-013 angepasst). Tests: `gcw_app/test/persistence_test.dart` (13), `gcw_core/test/run_timeout_test.dart` (4), `gcw_server/test/jobs_timeout_test.dart` (2). Neue Abhängigkeit nur für Tests: `shared_preferences_platform_interface` 2.4.2 (exakt, schon transitiv). Abweichungen/offen: (1) Q-32 bleibt offen: Der Test belegt nur die Mock-Plattform (Schlüssel danach ohne `flutter.`), nicht Android/iOS/Web mit echten 3.x-Daten; `migrateLegacyPrefs` läuft heute bei jedem ersten Öffnen, die Schema-Migration (STATE-017) und der Aufruf mit `removeLegacy: true` existieren im Prototyp noch nicht; (2) das Zeitlimit wirkt am Zustand sofort, das Tool hält erst an `checkpoint()` (synchroner Code bleibt unterbrechbar nicht, RUN-009); (3) TEST-036 nicht gelaufen: kein Chrome installiert, Edge (`CHROME_EXECUTABLE`) lädt die Test-Suite nicht (Timeout), kein `run_web_test.dart`; (4) Handbuch-Quellen (`45-jobs`, `65-server`, `75-abhaengigkeiten`, `96`) nennen noch `syncTimeout`/`GCW_TIMEOUT_MS`: Schritt 7.
**Schritt 5a erledigt (ADR-0044, ADR-0049 Teil, R6-1/2/3/10):** analyze sauber; Kern 179, Server 27, App 128 Tests grün; Generator `--check` grün. Neu: `gcw_app/lib/src/{run_area,run_session}.dart` (`GcwRunArea`, `createToolSession`), `ToolSession.clear()` (Kern), `TabFrame.session` + `TabsController.sessionFor/sessionFactory` (Sitzung gehört dem Tab, `closeTab/closeCurrent/pop/leaveTool/dispose` entsorgen), `ToolTile` mit Pille „Fortsetzen“ (offener Tab, sonst letzter Verlaufsstand) und Zeilenmenü (kompakt Langdruck-Sheet, ab 600 dp sichtbares ⋮), 10 Schlüssel en+de. `JobController`/`GcwJobArea` gelöscht; Tests: `run_area_test.dart`, `tool_tile_test.dart`, `test/support/fake_run_controller.dart` (TEST-032). Abweichungen/offen: (1) „Seitenmenü“ als sichtbares ⋮ an der Zeile gedeutet (UI-Spec `GcwListItem`), nicht als Sidebar (die gab es schon); Menü: „In neuem Tab öffnen“, Favorit; (2) unter `auto` rechnet die Seite jetzt live (250 ms) und beim Öffnen sofort, aber nur im sichtbaren Tab und nur wenn Textfelder gefüllt sind (leer → `clear()`, kein Fehler); Run-Knopf nur unter `manual`; (3) Knopf und Hinweis liegen in `GcwRunArea` (Ergebnisbereich, RUN-026), nicht mehr im Formular; (4) `cancelled` wie `idle` nur nach Nutzer-Abbruch, sonst bleibt das Ergebnis (kein Flackern bei Live-Eingabe); (5) `ErrorCenter` ist nicht an `RunController.onInternalError` angeschlossen (RUN-018 offen, App hat noch keinen Anschluss); (6) `resultPreview` aus dem Lauf wird noch nicht befüllt (Schritt 5b); (7) Echtzeit-Test von 500 ms/Abbruch nur im Kern (fake_async), App-Tests nutzen den Fake; echte `pump(Dauer)` mit `checkpoint()` bleibt problematisch (siehe 4a); (8) Test „Verlauf/Tab“ fanden den Text jetzt auch im Ergebnis, auf das Eingabefeld eingeschränkt; Icon-Suche auf Tooltip „Copy to new tab“ umgestellt; (9) Menüknopf unten (fünftes Ziel, ADR-0049 Nr. 5) nicht Teil von 5a.

**Schritt 5b erledigt (ADR-0047/0048/0049, R6-4/5/6/11/12/16/18/19/20):** analyze sauber; Kern 185, Server 27, App 163 Tests grün; Generator `--check` grün; `flutter build web` ok. Neu: `gcw_app/lib/src/{tabs_sheet,share_dialog}.dart`, `views/{tool_view,custom_views,symbol_table_view}.dart`; Kern: `CustomBody`/`CustomKind`, `SymbolTableBody`, `HasSymbolHooks`/`SymbolTableHooks`/`parseSymbolTable`/`sortSymbols`/`encodeSymbols` (`symbols.dart`), `ToolEntry.openActionsFor`; `TabsController.closeAll/setResultPreview`, `previewOf` mit Vorrang der View-Vorschau; `buildToolLink`. Tabs = Bottom-Sheet (feste Kopfzeile „Neu“/„Alle schließen“, aktueller Tab mit Rahmen+Auswahl, Vorschau aus Snapshot, Tiefe, `resultPreview` aus dem Lauf und nach Neustart da); `TabsPage` entfernt. Tool→Tool: Aktionsknopf, Rahmen-Zurück und Systemzurück (`PopScope`) poppen den Stapel. Beispiele: `divide` (Eingabe-View), `slow_counter` (Ausgabe-View, `NumberOutput` bleibt), `flag_lookup` als `SymbolTableBody` (`sortHook` nach Name, `encodeHook` Zwei-Buchstaben-Paare). Menü: fünftes Ziel unten, Standard `menuInNavigationBar = true`; **360 dp/Textskala 3.0 (en, de): kein Überlauf, kein Rückfall nötig** (Menü-Sheet musste scrollbar werden, sonst 118 px Überlauf). Tests: `tabs_sheet_test`, `open_tool_test`, `share_dialog_test`, `tab_host_menu_test`, `custom_views_test`, `symbol_table_test`, `result_display_copy_test`, Kern `symbol_table_test`; fünf bestehende Tests an Sheet/Menü angepasst. Abweichungen/offen: (1) `customViews` handgeschrieben statt generiert (NAV-016), `ToolViewBuilder.previewOf` hat zusätzlich `title`, `build` darf `null` liefern; (2) Ausgabe-View arbeitet mit `NumberOutput`, nicht `CustomOutput` (Server-Test erwartet `type: number`); (3) QR wird nicht gezeichnet (Platzhalter, keine Abhängigkeit), Teilen = kopieren; (4) `SymbolTableBody` im Prototyp ohne Bilder, nur `case_sensitive`/`ignore` aus `config`; (5) Tabs-Sheet auf breiten Fenstern ebenfalls als Sheet (Seitenleiste öffnet es); Tiefe nur Text; (6) „Neu“ nutzt `ToolsPage(showGroups: false)` ohne Suche; (7) `dart format` formatierte dabei 29 Dateien, auch unberührte (nur Layout); (8) Spec/ADR/Handbuch (Schritt 7) noch nicht nachgezogen, `AssetRef` (NAV-029) weiter offen, Gerätetest QR-Lesbarkeit (Q-31) offen.

**Schritt 6 erledigt (R6-7, Architekturtests, Spec ARCH-017–032):** analyze sauber; Kern 221, Server 29, App 163 Tests grün; Generator `--check` grün. Neu: `gcw_core/test/architecture_rules_test.dart` (alle drei Pakete, je Regel Prototyp-Test + Selbsttest), `gcw_core/test/support/arch_scan.dart` (reine Funktionen, `archExceptions`), Server `architecture_test.dart` um ARCH-030 erweitert; alter Kreuz-Tool-Test aus `architecture_test.dart` entfernt (jetzt ARCH-021, `_common` nur noch kategorieintern), `stripComments` zieht nach `arch_scan.dart` um (Zeilen bleiben erhalten, Strings werden respektiert). Spec: `18-architekturqualitaet.md` §6 (Regeln) und §7 (Inventar Regel → Test → Lücke), README-Landkarte/Protokoll [R6-S6]. Inventar-Kurzfassung: vorher geprüft nur ARC-002/030/031/008, TOOL-023/008/003 (Eindeutigkeit), RUN-002; neu Importgrenzen je Paket (inkl. pubspec), Tool-Ordner-Vertrag, zentrale Handimporte, Wrapper-Tabelle, Textschlüssel statisch/en/de, Zyklen, IDs, Tool-Art ↔ `codec`, Generat-Drift, verbotene APIs, OpenAPI. **Verstöße im Prototyp: keine, keine Ausnahmen** (`archExceptions` leer; `ValueKey('tool.${...}')` in `tool_tile.dart` gilt als Widget-Schlüssel, nicht als Textschlüssel). Offen (bewusst nicht gebaut): `pubspec_test` (DEP-003/004/006/012/014/015), `platform/`-Regeln ARC-012–014 (Prototyp hat keinen `platform/`-Ordner), L10N-021, Spezifikations-ID-Konsistenz (Handbuch Schritt 7). `de` ist im Prototyp vollständig (Test erzwingt das im Prototyp; im Zielbild reicht L10N-008-Fallback).
**Schritt 6b-A erledigt (ADR-0051, Offene-Punkte 1+2):** analyze sauber; Kern 235, Server 29, App 168 Tests grün (vorher 221/29/163); Generator `--check` grün; `flutter build web` ok, 24 `main.dart.js_<n>.part.js`, `view.divide`/`view.counter`/`symbols.painter` je nur in einem Teil (`_4`/`_2`/`_6`), nicht in `main.dart.js`. Neu/geändert: Views nach `gcw_app/lib/tools/math/divide/view.dart`, `gcw_app/lib/tools/jobs/slow_counter/view.dart` (je `createView()`), Maler `gcw_app/lib/tools/symbols/flag_lookup/painter.dart` (`createPainter()`, `CustomPainter`-Kachelstreifen), `gcw_app/lib/src/views/symbol_painter.dart` (`SymbolPainterBuilder`, `SymbolPaintRequest`), `views/custom_views.dart` nur noch Zugriff (`hasCustomView`, `ensureCustomView`, `customViewFor` = geladen oder `null`, analog Maler; austauschbarer Lader für Tests); generiert `gcw_app/lib/tools/generated/custom_views.g.dart` durch `gcw_core/tool/gen.dart` (Abschnitt 4b, `parseAppToolFiles`/`appToolProblems`/`renderCustomViews` öffentlich); `ToolPage` lädt beim Öffnen mit Platzhalter (`view.loading`, Text `view_loading` en/de), Ladefehler → Standardformular + `FlutterError.reportError`; `TabsController.load` lädt Views offener Tabs nach; Kern `SymbolEntry.image` + `isRelativeAssetPath`. Tests: `gcw_core/test/generated_views_test.dart` (erfundene Ordner im Speicher), ARCH-033/034/035 in `architecture_rules_test.dart` (+ Scanner in `arch_scan.dart`), Kern- und App-`symbol_table_test`, `custom_views_test` (lazy, Platzhalter, Ladefehler). Doku: `adr/ADR-0051-generierte-views-und-symbolmaler.md`, `adr/README.md`, Spec BODY-012–014, NAV-034, ARCH-033–035, TEST-039/040, `02-tool.md` Tabellenzeile, `spec/README.md` (Landkarte, Protokoll), A-43/A-44, `prototype/README.md` (Zeilen „Eigene Views“, „SymbolTableBody“), **neues Handbuch-Quellkapitel `handbuch/src/25-views-und-maler.md`** (nicht in `nav.json`, Schritt 7), Zeile in `00-aenderungen-r6.md`. Abweichungen/offen: (1) gespiegelter App-Ordner statt Kern-Ordner (A-43; Kern bleibt flutterfrei, V5 nach S-14); (2) Widget-Tests laden alle deferred Teile vorab (`preloadViews` in `test/support/pump.dart`, TEST-040): `loadLibrary()` läuft nicht unter `pumpAndSettle`, und nach einem Laden im echten Loop kamen spätere `loadLibrary()` im gefälschten Loop nicht mehr an (beobachtet, Ursache ungeklärt); (3) `flag_lookup` unverändert mit `run.dart` und im Server `exposed` (Standard; `api_test` Z. 133) – das widerspricht BODY-011/„omitted“, ist aber der heutige Prototyp-Stand (Asset-Port-Beleg) und wurde nicht geändert; (4) `SymbolEntry.image` wird nicht angezeigt (keine Bilder, Punkt 3 `AssetRef`-Spike offen); (5) Handbuch-Kapitel 12/15/22/60 nennen noch die Handliste: Schritt 7.
**Schritt 6b-B erledigt (ADR-0052, Offene-Punkte 3: Dateien, Bilder, Teilergebnisse):** analyze sauber (2 `strict_raw_type`-Warnungen in `files_api_test.dart` behoben); Kern 266, Server 42, App 184 Tests grün (vorher 235/29/168); Generator `--check` grün (13 Tools, 209 Texte); `flutter build web` ok, 27 `main.dart.js_<n>.part.js` (Laufcode von `checker_image` in Teil `_20`, Tool-Definitionen wie bei allen Tools in `main.dart.js`; Laufzeit/Speicher im Browser nicht gemessen). Neu: Kern `src/files.dart` (`FileValue`, `AssetRef`, `AssetStore`, `fileFromJson`/`fileToJson`), `FileFieldKind` in `fields.dart`, `BinaryOutput` in `output.dart`, `ctx.partial` und `RunState.partial` in `run_contract.dart`; Tools `files/hex_dump`, `images/checker_image` (reines Dart-PNG, Aktion „In Hex-Dump öffnen“); App `src/file_picker_port.dart` (`FilePickerPort`, `UnwiredFilePicker`), `src/fields/file_field.dart`, `TabSnapshot.assets` (Speicher je Tab, `closeTab` leert), Bildausgabe per `Image.memory`; Server Base64-Dateien, `GCW_MAX_BODY_BYTES` (413 `payload_too_large`), `partial` im Job (nach Abbruch abrufbar), `flag_lookup` `omitted` (404). Tests: `gcw_core/test/files_test.dart`, `run_partial_test.dart`, `gcw_server/test/files_api_test.dart` (u. a. Kreislauf Bild → Datei, Abbruch mit `partial`, Body-Grenze), `gcw_app/test/files_app_test.dart` mit `test/support/fake_file_picker.dart` (nicht verdrahtet, Fake-Port, Abbruch, „Datei nicht mehr da“ ohne Dialog, Tab schließen gibt frei, Neustart, Tab kopieren, Tool→Tool), `run_area_test.dart` (Teilergebnis, Abbruch verwirft). Doku: `adr/ADR-0052-dateien-assetref-teilergebnisse.md`, `adr/README.md`, Spec TOOL-054–057, OUT-010–012, NAV-035–039, RUN-031–033 (RUN-006/029 präzisiert), BUILD-029/030, UI-029, TEST-041, CHK-046, `spec/README.md` (Landkarte, Protokoll), A-45–A-49 (A-37 aktualisiert), `prototype/README.md` (Zeilen „Dateien (Eingabe)“, „Dateien zwischen Tools“, „Bildausgabe“, „Teilergebnisse“, `SymbolTableBody`), **neues Handbuch-Quellkapitel `handbuch/src/26-dateien-bilder-teilergebnisse.md`** (nicht in `nav.json`, Schritt 7), Kapitel 25 (`flag_lookup`-Hinweis), Zeile in `00-aenderungen-r6.md`. Abweichungen/offen: (1) `OpenToolAction.values` statt eines Feldes `assets` (Abweichung von ADR-0048 Nr. 9); (2) Dateiauswahl nicht verdrahtet, kein Paket (A-45); (3) keine Summengrenze je Tab (A-46); (4) Abbruch verwirft das Teilergebnis in der UI, der Server behält es (A-47); (5) Server ohne Streaming, 1 MiB je Feld, 2 MiB je Body (A-48); (6) `BinaryOutput` ohne Speichern/Teilen (A-49); (7) `_duplicate` und `snapshotPreview` lesen `tab.entry` weiter erst beim Aufruf (nicht angefasst); (8) Handbuch-Kapitel 13/35/45/60/65 nennen die neuen Typen noch nicht: Schritt 7; (9) ADR-0051 Nr. 5 („flag_lookup exposed“) ist überholt.

**Schritt 6b-C erledigt (ADR-0053, Server-Isolate, RUN-034–037, BUILD-031):** analyze sauber; Kern 266, Server 50, App 184 Tests grün (vorher 266/42/184); Generator `--check` grün; Server-Binary gestartet (`PORT=8099`, `POST /tools/rotation_rot13` → `sections`, `/health` ok), danach beendet. Neu/geändert: `gcw_server/lib/src/isolate_run.dart` (`spawnToolRun`, `CatalogLoader`, `productCatalog`), `jobs.dart` (Isolate-Pfad, `kill(immediate)` in `_complete`, `Job.exited`), `config.dart` (`useIsolate`, `GCW_ISOLATE`), `server.dart` (`GcwApi(config, {catalog})`, Export `CatalogLoader`/`productCatalog`); Test `gcw_server/test/isolate_test.dart` (8 Tests: Endlos-Tool `test_hang` nur in `hangCatalog`, Limit → 504 und Server antwortet währenddessen, `DELETE` beendet, `exited` nach Limit/Abbruch, Teilergebnis/Endergebnis, `GCW_ISOLATE=0`, Konfiguration, Startkosten, `kill` + `onExit`). Gemessen ≈ 0,4–0,6 ms je Lauf (Windows, Dart 3.14). Entscheidung: **eine Regel**, Isolate immer, Schalter nur `GCW_ISOLATE` (kein Schalter je Tool). Architektur: ARCH-019 präzisiert (`dart:isolate` im Server erlaubt, `arch_scan.dart` `_serverDart`, Selbsttests ergänzt; Kern weiter verboten, ARCH-017). Doku: `adr/ADR-0053-server-isolate.md`, `adr/README.md`, Spec RUN-034–037 (`19-lauf.md` §7, RUN-030 präzisiert), BUILD-031 (BUILD-013 ergänzt), `spec/README.md` (Landkarte, Protokoll), A-50–A-52 (A-22 aktualisiert), `prototype/README.md` (Zeile „Server-Läufe im Isolate“), **neues Handbuch-Quellkapitel `handbuch/src/66-server-laeufe-beenden.md`** (3 Mermaid-Diagramme, nicht in `nav.json`), Ergänzungen `45-jobs.md`/`65-server.md` (`syncTimeout`/`GCW_TIMEOUT_MS` → `GCW_RUN_SYNC_MS`, RUN-019 30 s), Zeile in `00-aenderungen-r6.md`. Abweichungen/offen: (1) `GcwApi`/`JobRegistry` haben einen zusätzlichen optionalen Parameter `catalog` (Test-Haken, abwärtskompatibel); (2) nur Windows gemessen (A-50), keine Obergrenze für gleichzeitige unbeförderte Läufe (A-51), Sendbarkeit künftiger Typen (A-52); (3) Handbuchkapitel 65 enthält weiter Vor-R6-Text (`_runSync`, `JobTool`), nur die Konfigurationsstellen sind nachgezogen (Schritt 7); (4) die Datei `C:\workspace\GCWizard\test\run_area_test.dart` im Projekt-Root ist ein Altartefakt und wurde nicht angefasst.
**Schritt 7a erledigt (Links/nav, `handbuch/tool/relink.py`):** kaputte Links in `handbuch/src/` 380 → 0 (378 per Skript, 2 von Hand); `nav.json` (43 Kapitel, 9 Gruppen) und README-Kapiteltabelle aus `src/` neu erzeugt (32 Motive stimmt); Verweise auf alte Kapitelnamen in `spec/`, `adr/`, `anforderungen.md` ersetzt. Offen/Heuristik: (1) UI-Spec-Links auf die alten Dateien (`05-app-rahmen`, `04-ui-kit`, `02-theme-schrift-sprache`, `08-web-und-plattform`, `01-architektur`, `09-tools`, `10-tests`, `README`, `ai/ENTSCHEIDUNGEN`) wurden **inhaltlich** auf `02-framework`, `03-objektkatalog`, `01-grundlagen`, `04-tool-abdeckung`, `07-gui-tests`, `00-plan-und-entscheidungen` abgebildet; Anker (`#…`) bleiben unverändert und können ins Leere zeigen (nicht geprüft). (2) Link auf das nicht mehr vorhandene UI-Handbuch (`40-objektkatalog.md`) in Kapitel 57 durch Klartext ersetzt. (3) Textkorruption im Handbuch: E → i (z. B. „intscheidung“, „irgebnis“, `RiADMi.md` statt `README.md`), nur den Linkfall in Kapitel 95 repariert; Rest nicht angefasst. (4) `html/` ist veraltet (build.py braucht Node); `check.py` meldet fehlende/veraltete Diagramm-SVGs und alte HTML-Linkziele, erwartet bis zum Neubau. (5) `review/opus-5.5-handbuch-*.md` nennt alte Namen (historisch, nicht geändert).

**Schritt 7b-1 erledigt (Handbuch-Quellen an Prototyp-Stand und ADR-0043…0053 angepasst, 2026-12-11):** `relink.py` meldet 0 kaputte Links, `nav.json` (43 Einträge) und README neu erzeugt (Titel 45: „Lauf-Vertrag: ein `run` für jedes Tool“), alle Mermaid-Blöcke haben `%% caption:` (4 fehlende in Kapitel 25 ergänzt), Code-Fences je Datei gerade, kein `build.py`. Geändert: **45** (neu gefasst, 16 Abschnitte, 4 Diagramme), **30** (neuer Abschnitt 15 „Persistenz im Detail“, 2 Diagramme), **65** (Abschnitte 5/6 neu: `200`/`202`, Job-Abruf, `omitted`, Base64, `catalog`), **90** (1.1 „Der Weg von der Änderung bis zum Artefakt“ mit Flowchart, Geheimnisse, Generator 4b, Architekturtests), **16** (Abschnitt 5a ARCH-017–035), **60** (5.4/5.5), **12/20/40/13/15/22/35/08/06/07/10/02/01/55/56/57/75/85/88/95/96** an den betroffenen Stellen (Begriffe `JobTool`/`longRunning`/`JobController`/`GcwJobArea`/`JobEvent`/`resultEvents`/`_runSync`/`syncTimeout`/`TabsPage`/`SecretStore`/`flutter_secure_storage` ersetzt oder als „entfallen“ markiert; Tool-Seite, Tabs-Sheet, Aktionsspalte, Fortsetzen-Pille, `qrMaxBytes`, `FileFieldKind`, Symbol-Hooks, `flag_lookup` ist `omitted`), 15 neue Glossarbegriffe, Übersicht in `00-aenderungen-r6.md`. **Offen/Befunde:** (1) `gcw_app/test/run_area_test.dart` existiert **nicht** (nur `support/fake_run_controller.dart`; die gleichnamige Datei im Projekt-Root ist ein Server-Test-Altartefakt), Übergabe 5a/TEST-032 sind insoweit zu korrigieren oder der Test nachzuholen; (2) Kapitel 96 nennt in Prosa noch einzelne Bestandsnamen, Beispiele zum Lauf sind angepasst; (3) Screenshots (`!shot`) zeigen teils den Stand vor R6, Neuaufnahme in Schritt 8; (4) Spec-Funde nur gemeldet: `spec/15-jobs.md` (6 Treffer, Kapitel überholt, JOB-Regeln ENTFALLEN), `02-tool.md`, `03-zustand.md`, `13-ui-delta.md`, `19-lauf.md`, `README.md` nennen alte Begriffe nur in ENTFALLEN-Zeilen; (5) Text im Handbuch weiter mit der Korruption E→i (z. B. „iin Tool“ in Glossar „Vorschau“), nicht angefasst; (6) die Bestätigung der Persistenz auf Android/iOS/Web (Q-32) und TEST-036 bleiben ungeprüft.

**Schritt 7b-2 erledigt (fehlende App-Tests, Handbuch-Quellen UI, Farbfelder, 2026-12-07):** analyze sauber; App **178** Tests grün (Ausgangslage laut Übergabe 184, tatsächlich waren es vor dem Schritt 164: die Datei `run_area_test.dart` fehlte, die Zahl 184 stammte aus einem Lauf mit ihr; die neue Datei hat **14** Tests, ihr Umfang weicht also vermutlich vom Original ab). **Teil A:** neu `gcw_app/test/run_area_test.dart` (Balken bestimmt/unbestimmt, unter 500 ms nichts, „Abbrechen“, Ergebnis ersetzt Balken, Teilergebnis erst ab sichtbar/Ende ersetzt/Abbruch verwirft, Run-Knopf nur unter `manual`, „veraltet“, Auto→Manuell ohne Rückweg, Tab-Besitz: Seite weg bricht nicht ab, `closeTab` bricht ab, Textskala 3,0 bei 360 dp); Befund: Eine Eingabe nach einem Ergebnis ohne vorherigen Text löscht es über `clear()` (leere Eingabe), darum füllt der „veraltet“-Test das Feld vorab; Kommentar in `tool_tile.dart` an die Aktionsspalte angepasst. Die gleichnamige Datei im Projekt-Root `test/` blieb unberührt. **Teil B (nur Quellen, `html/` weiter veraltet):** `06` (Aktionsspalte/Fortsetzen-Pille neu, kaputter Absatz repariert), `07` (neu §7.2 Lauf-Fläche, §7.3 `display`/`copy`), `08` (§4.1 Tabs-Sheet, §4.2 Tool→Tool, §4.3 Menü als fünftes Ziel, §4.4 Teilen/QR), `35` (fünftes Ziel, Teilen, Lauf je Frame), `45` (§15 Testzeile), `95`, `01`, `00-einstieg`, `03-konzepte`, `00-aenderungen-r6`. **`03-konzepte.md` war beschädigt:** jedes große „S“ war zu „t“ geworden (z. B. „tpezifikation“, GitHub-Links `t-Man42`); repariert mit einem Wörterbuchabgleich gegen die übrigen Kapitel und die alte `html/03-konzepte.html` (Skript gelöscht, rund 55 verschiedene Wörter), danach per Stichprobe geprüft. **Farbfelder (R6-23):** `build.py` `inline()` kennt `{{sw:#RRGGBB}}` (`py_compile` ok, nicht ausgeführt), `assets/extra.css` `.sw`, Marker in `09-ui-design.md` (36) und `56-objektkatalog.md` (2) vor Hex-Werten in Code-Spans außerhalb von Codeblöcken. `relink.py`: 0 kaputte Links; Code-Fences gerade; Mermaid mit `%% caption:`. **Marker für die Screenshot-Runde** (`<!-- SHOT: … -->`): `start-liste-aktionsspalte-breit`, `start-liste-langdruck-sheet-kompakt`, `start-liste-fortsetzen-pille` (06, 01), `tool-lauf-fortschritt-bestimmt`, `tool-lauf-manuell-veraltet` (07, 01), `tool-datei-hexdump`, `tool-bild-aktion-oeffnen` (01), `tool-aktion-oeffnen-in`, `tool-kind-zurueck` (01), `tabs-sheet-handy`, `tabs-sheet-tiefe` (08, 01), `leiste-fuenf-ziele-handy`, `teilen-dialog-qr` (08, 01). Offen: `html/` neu bauen (Schritt 8, braucht Node), alte `!shot`-Bilder (Tabs-Seite, Job-Balken) ersetzen.

**Schritt 7c erledigt (Übersichtsbilder Kap. 10 §1a):** drei große Mermaid-Übersichten (Bausteine, Laufzeit, Build/Erweiterung) in `handbuch/src/10-architektur.md` §1a; `relink.py` 0 kaputte Links. `ErrorCenter` ist im Prototyp keine Klasse (nur `onInternalError`), im Bild so vermerkt.

**Schritt 8a erledigt (Varianten geprüft, Screenshots neu, 2026-12-07):** Flutter 3.50.1. `pub get` ok, `gen.dart --check` ok (13 Tools, 209 Texte, 2 Sprachen), `flutter analyze` 0 Befunde, Tests grün: Kern **266**, Server **50**, App **190** (178 + 12 neu in `gcw_app/test/flavor_config_test.dart`: drei Flavors, je App-ID/App-Name aus `build.gradle.kts`, Logo-Ressource, Web-Präfix über neue reine Funktion `storagePrefixFor` in `flavor.dart`; Manifest nur über Ressourcen). **Varianten Web:** `flutter build web` (normal), `--dart-define=APP_FLAVOR=gold`, `=nightly` je ok; Kennzeichen nur im JS (`gold/` bzw. `nightly/` je 1×, im Normal-Build 0×), `index.html`/`manifest.json` heißen in allen drei `gcw_app` (Flutter-Vorlage, wie Kap. 70 §8 sagt). Android nicht gebaut (Vorgabe). Server: `dart compile exe` ok, `/health` → 200 `{"status":"ok"}`, Prozess beendet. **Bilder:** neu `handbuch/tool/shots.py` (Edge headless, eigener WebSocket-/DevTools-Client, eigener Server mit SPA-Rückfall für Deeplinks) und Doku-Szenen `gcw_app/lib/src/shot_scenes.dart` (nur mit `--dart-define=SHOT_SCENES=true`, im Normal-Build nachweislich entfernt: `SHOT_READY` 0×; Aufruf in `main.dart`). Aufgenommen hell/dunkel: 13 Marker-Motive, neu `proto-tabs-sheet`, neu aufgenommen `proto-start-de`, `proto-start-expanded`, `proto-tabs-expanded`, `proto-job-progress` (jetzt `GcwRunArea`, 900 dp); `proto-tabs-page` gelöscht und in 08, 30, 57 durch `proto-tabs-sheet` ersetzt, in 01 durch `tabs-sheet-handy`. Alle 90 Dateien > 10 KB, hell ≠ dunkel; 10 Motive angesehen. Marker in 01, 06, 07, 08 durch `!shot`/`!shots`/`!wide` ersetzt (je Motiv höchstens 2×), README „Bilder“: 45 Motive, Verfahren. **Abweichungen/Befunde:** (1) Tool→Tool geht im Prototyp nur Alphabetwerte → ROT-13 (und Bild → Hex-Dump); 01 §3.4 nannte die Richtung falsch, korrigiert. (2) `tabs-sheet-tiefe` bei 900 dp, weil das Tabs-Sheet auf dem Handy im Tool nicht erreichbar ist (Leiste fehlt im Tool). (3) Tab-Vorschau zeigt rohe Schlüssel `rotation_rot13.col_shift`/`col_text` (Tabellenkopf unübersetzt, sichtbar in `tabs-sheet-handy`, `tabs-sheet-tiefe`), nicht behoben. (4) Dialogtitel „Share“ erscheint in Monospace-Schrift (`teilen-dialog-qr`), nicht behoben. (5) Bestehende Dubletten `proto-tab-copy` = altes `proto-tabs-page` (Inhalt), `proto-tab-copy` zeigt also weiter die alte Tabs-Seite. (6) `html/` nicht neu gebaut (Node fehlt).

**Schritt 8c erledigt (Anker, spec/15, Build, Prüfläufe, Konsistenz, 2026-12-07):** **Anker:** 95 Markdown-Links mit `#anker` in `handbuch/src`, `spec`, `adr`, Root-`*.md` geprüft, **0 davon zeigen in `ui/doc/spec`** (die alten UI-Anker aus 7a existieren in den Quellen nicht; nichts zu korrigieren). 90 passen zum `slug()` von `build.py`, 4 nur zum GitHub-Stil („4.3“ → `43-…`, Umlaute bleiben), 1 war tot (`#8-verlauf` → `#8-verlauf-state-015`). Im Projekt gilt der GitHub-Stil (Markdown), darum setzt `build.py` jetzt zusätzlich zu `id=slug` einen Anker `<a id="gh_slug">` in jede Überschrift. **spec/15-jobs.md:** Kopf (Vorschlag, 2026-12-07), Titel „Server-Jobs“, Verweis RUN-001–037, JOB-024 nennt `ToolEntry.timeLimit`; alte Begriffe stehen nur noch in ENTFALLEN-Zeilen. Gefunden: 37 ENTFALLEN-Zeilen in `02, 04, 05, 08, 09, 12, 15` hatten kein führendes `|` (renderten nicht als Tabelle), repariert; `09-build-server.md` BUILD-007/026 ohne `/tools/<id>/jobs`; `spec/README.md` Landkarte. **Build:** `python handbuch/tool/build.py` mit Edge, mermaid-cli **12.2.0 gepinnt** (`MERMAID_CLI` in `build.py`, `executablePath` aus `PUPPETEER_EXECUTABLE_PATH`), 43 Kapitel, 164 Seiten (ohne `ui/`), 155 SVG, keine Render-Fehler, die sechs Übersichten von Kap. 10 sind dabei; Fix in `build.py`: Diagramm-Links in Unterordnern bekamen den Präfix doppelt (Spike s13). **Prüfen:** `check.py` ok; neu `handbuch/tool/check_html.py` (relative Links und `#id`, Tabellen je Quelle, verwaiste Tabellenzeilen, Mermaid-Reste, hell/dunkel-Bilder, rohe Marker, Farbfelder 40 `class="sw"`, Fence-Parität aller `*.md`) ok. Dabei **Textkorruption durch Python-Escapes** gefunden und behoben: Steuerzeichen (`\f`, `\a`, `\t`) statt `f`/`a`/`t` in `offene-fragen.md` (A-45), `00-aenderungen-r6.md`, `ADR-0030`, `prototype/README.md` (Zeilen 98–101, eine zerrissene Tabellenzeile „Teilergebnisse“ neu gefasst), `spec/02-tool.md`; `zielbild.md` §7 hatte einen zerstörten Mermaid-Fence (Diagramm war Code), jetzt Lauf-/Isolate-Text nach ADR-0044/0053; ARCH-019 hatte unmaskierte `|` in der Zelle. **Konsistenz:** „vier Ziele“ → fünf (Menü) in 01, 05, 35, 55, 57, 60, 96, `prototype/README.md`, DELTA-033; „Tabs-Seite“ → Tabs-Sheet (07, 08, 30, 55, 60, Prototyp-README); Verlauf „50/1.000 (STATE-010)“ → keine feste Grenze, `keepDays`/`keepEntries` (A-25, STATE-041; Verweise in 03, 30); Suche: `keywords` sind im Prototyp ARB-Schlüssel (geprüft in `definition.dart` und `app_de.arb`), Prototyp-README angeglichen; QR nur 1.000 (`qrMaxBytes`), nichts zu ändern; `ErrorCenter` in 57 als Zielbild gekennzeichnet (40, 10, 45 taten es schon); „Seitenmenü“ nur noch als Hinweis auf die Aktionsspalte. **Hinweis:** Python-Skripte nie per Pipe aus PowerShell mit Umlauten füttern (`?` statt `ü`); Skript als Datei schreiben.
### 0.1 Arbeitsregeln der Maintainer für R6

- Ein Schritt nach dem anderen. Nach jedem Schritt Meldung an die Maintainer und hier eintragen; der nächste Schritt startet erst nach Bestätigung.
- **Das HTML-Handbuch wird nur einmal gebaut, in Schritt 8** (`handbuch/tool/build.py`). Bis dahin nur `handbuch/src/*.md` ändern.
- Änderungen sind im Handbuch **hervorzuheben**: Marker `> **Änderung (Review R6):** …`, Übersicht in `handbuch/src/00-aenderungen-r6.md`.
- Nur in `refactoring/arc/` schreiben. `refactoring/ui/` bleibt unverändert (Konflikte nur in `ui-abgleich.md`).
- Links auf Code im Handbuch: `https://github.com/S-Man42/GCW4.0/blob/main/<Pfad>` (auch für noch nicht vorhandene Dateien).
- **Keine `sleep`/Warteschleifen/Polling**, außer technisch zwingend und dann minimal. Befehle laufen im Vordergrund und kehren selbst zurück.
  Browser-Läufe nur über selbstbeendende Testläufer (`dart test -p chrome` mit `CHROME_EXECUTABLE`), nie ein fremdes `msedge` anfassen.
- Prototyp muss in allen Varianten kompilieren und alle Tests bestehen; Handbuch ohne tote Links und Darstellungsfehler. Minimal-invasiv, Budget knapp.

### 0.2 Werkzeuge (einmalige Freigabe der Maintainer)

Flutter 3.50.1 / Dart 3.14.0 liegt in `C:\Users\MarkLorenz\dev\flutter` (außerhalb des Projekts, kein PATH-Eintrag). Nur mit Session-PATH:
`$env:PATH="$env:USERPROFILE\dev\flutter\bin;$env:PATH"; $env:CI='true'; $env:FLUTTER_SUPPRESS_ANALYTICS='true'`.
Ausführungsverzeichnis `refactoring/arc/prototype` (de-facto Mini-Projekt; AGENTS nennt `mini/`). Reihenfolge:
`flutter pub get` → `cd packages\gcw_core; dart run tool/gen.dart` (erzeugt `.g.dart`) → `flutter analyze` →
`dart test packages/gcw_core` und `dart test packages/gcw_server` (beide aus dem Prototyp-Wurzelordner) → `cd packages\gcw_app; flutter test`.
**Stand: analyze sauber · Kern 95 · Server 22 · App 80 Tests grün.**

Android (nur falls Schritt 2b später wieder aufgenommen wird): Android-SDK in `C:\Users\MarkLorenz\dev\android-sdk` (Plattform 36, Build-Tools 36.0.0, NDK 28.2.13676358, CMake, Emulator, Lizenzen akzeptiert), AVD `gcw_test` in `C:\Users\MarkLorenz\dev\android-avd`, JDK 25 in `C:\Program Files\Java\jdk-25.0.4.7-hotspot`. Session-Variablen `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `JAVA_HOME`, `ANDROID_AVD_HOME` (kein `flutter config`). Der neue `sdkmanager` kennt nur Pfade mit Schrägstrichen (`platforms/android-36`); Gradle konnte die NDK nicht selbst nachinstallieren, sie wurde von Hand installiert. `flutter build apk --debug --flavor normal --dart-define=APP_FLAVOR=normal` in `packages/gcw_app` baut (ca. 5 Min beim ersten Mal); der Emulator lief mit `-no-window -gpu swiftshader_indirect` und WHPX. Zurzeit läuft nichts davon.

### 0.3 Schritte

| Schritt | Inhalt | Stand |
|---|---|---|
| 0 | Bestandsaufnahme und Plan | erledigt |
| 1 | Streichungen/Klärungen: Punkte 9, 13, 14, 15, 21, 24, Link-Basis | erledigt |
| 1b | Aufräumen von Verlauf/Zwischenablage nach X Tagen / Y Einträgen (Einstellung), keine Tab-Obergrenze | erledigt |
| 2 | Spikes S-11 (Ordner pro Tool), S-12 (Lauf/Job), S-13 (Speicher) | erledigt |
| 2b | Android-Prüfung (Emulator, `shared_preferences` auf Android messen) | **zurückgestellt** (Maintainer, 2026-12-02: zu aufwendig/Budget; als Nachweis genügen Web-Build und Tests). Android-SDK ist installiert (siehe 0.2); nur eine Teilmessung liegt vor (S-13 Teil C). |
| 3 | ADRs und Vertrag: ADR-0044 bis ADR-0050 (Vorschlag), Spec-Regeln `spec/19-lauf.md` (RUN-001–030), `spec/20-ausgabe-body.md` (OUT, BODY), Ergänzungen in 01/02/03/04/08/09/12/13; JOB-001–017/021–023 und weitere alte Regeln ENTFALLEN | **erledigt (Vorschlag)**, Maintainer-Fragen in 0.6 |
| 4 | Kern im Prototyp: Lauf-Vertrag, Anzeige-/Kopierwert, Body-Varianten, Tool-zu-Tool, Läufe im Tab | offen |
| 5 | App im Prototyp (5a Listen/Tabs/Menü, 5b Lauf/Navigation/Beispiel-Tools): Punkte 1, 2, 4–6, 11, 16, 18–20 | offen |
| 6 | Architekturtests (Punkt 7): Vorschlag in `spec/`, tragende im Prototyp | offen |
| 7 | Spezifikation/ADR/Handbuch-Quellen nachziehen; Persistenz erklären (22), Farbfelder (23); `handbuch/nav.json` neu aus `src/` | offen |
| 8 | Abschluss: analyze/Tests/Generator `--check`/Web-Build/Server, Screenshots neu, **HTML-Handbuch einmal bauen**, Link-/Struktur-Check, Regel-Check 2.4 | offen |

### 0.4 Ergebnisse bisher

**Schritt 1:** Prototyp ohne Größen-/Mengenlimits, `SecretStore` und `flutter_secure_storage` entfernt, Speicher-Schreibfehler als typisierter Fehler
`error_storage_write` (nicht per Test belegt, da `SharedPreferences` sich nicht zum Scheitern bringen lässt), Einfügen aus der Systemzwischenablage
speichert in die App-Zwischenablage, Kontextmenü per Test belegt (Langdruck, Rechtsklick). Spec/ADR: **ADR-0043** (Vorschlag), ADR-0037 ersetzt,
ENTFALLEN-Regeln im „Änderungsprotokoll R6“ in `spec/README.md`. Handbuch: Marker, Übersicht `handbuch/src/00-aenderungen-r6.md`, 511 Code-Links auf GitHub.
`ui_kit` ist ein Ordner (`gcw_app/lib/src/ui_kit/`), kein Paket. Capabilities: nur reale Unterschiede (Kamera/Mikrofon werden nirgends genutzt, Teilen geht auch am Desktop).

**Schritt 1b:** Verlauf und App-Zwischenablage haben je `keepDays` und `keepEntries` (0 = aus). Standardwerte (ANNAHME A-25): Verlauf 30 Tage / 0, Zwischenablage 7 Tage / 0.
Aufräumen beim App-Start und nach Änderung der Einstellung (ANNAHME A-26), nicht bei jedem `add`. Reine Funktion `retentionDrops(...)` in `gcw_core/lib/src/retention.dart`.
Spec: STATE-041/042; STATE-009/010/016 ENTFALLEN. Tabs haben keine Obergrenze (Q-25). Server-Job- und Rechengrenzen (Q-26/Q-27) bleiben vorerst.

**Schritt 2 (Spikes, je `spikes/<name>/README.md`, Index `spikes/README.md`):**
- **S-12 Lauf-Vertrag:** ein Vertrag `FutureOr<Object> run(values, RunContext ctx)` (optional `Stream<RunEvent>`) für alle Tools, `JobTool` entfällt. Fortschritt erst nach 500 ms;
  `total == null` = unbestimmt (`LinearProgressIndicator` ohne `value`); Abbrechen ohne Schritte. Lauf gehört dem Tab/der Sitzung, nicht dem Widget (Test belegt Weiterlaufen ohne Zuhörer).
  Run-Button zentral: live mit 250 ms Debounce, Wechsel auf manuell wenn 2 Läufe in Folge ≥ 500 ms oder 1 Lauf ≥ 2 s (Startwerte, nicht kalibriert).
  Zahlen (Windows, Dart 3.14): `Isolate.run` leer 0,28 ms, 1 MB 1,84 ms; Timer-Versatz bei 2-s-Sync-Block 2048 ms (VM), 1001 ms (Edge, 1 s); kooperativ 62 ms bzw. 59 ms.
  **Grenze:** Synchroner Code ist nirgends unterbrechbar; im Web gibt es keine Isolates, lange Tools brauchen `checkpoint()` im Körper.
- **S-11 Ordner pro Tool:** geht nur als Workspace mit **zwei Paketen je Tool** (`tools/<id>/logic` reines Dart, `tools/<id>/ui` Flutter); lose Dateien außerhalb von Paketen scheitern,
  ein gemeinsames Tools-Paket mit Flutter zieht Flutter in den Server. Kosten ≈ 1.600 Pakete bei 800 Tools, Auswirkung auf `pub get`/IDE **nicht gemessen**.
- **S-13 Persistenz:** Prototyp nutzt `shared_preferences` (alte API `getInstance()`, Cache im Speicher) hinter dem asynchronen Port `KeyValueStore`, Schlüssel `v1/...`, Umschlag `{v,data}`.
  Web: localStorage-Grenze bei ≈ 5.081 Sätzen à 1 KiB (`QuotaExceededError`); IndexedDB über `package:web` laut `estimate()` ≈ 10,7 GB. `HistoryStore.add` lädt heute alle Sätze neu
  (10.000 Einträge: 1,4–3,5 s je `add`): Index im Speicher halten. Empfehlung: `KeyValueStore` für kleine Werte plus neuer `RecordStore` für Sammlungen (Web: IndexedDB).
  Gemessen mit Nachbau des Plugin-Musters, nicht mit dem echten Web-Plugin; iOS/Firefox/Safari nicht gemessen. Android nur teilweise (S-13 Teil C): Legacy-API schreibt in eine einzige XML-Datei mit `fsync` je Schreibvorgang, 9,3 ms je Satz bei 1.000 Sätzen, `add` mit Neu-Lesen 31,8 ms.

### 0.5 Entscheidungen der Maintainer (R6)

F1 Link-Basis GitHub `S-Man42/GCW4.0` (main) · F4 SecretStore entfernt, Mapbox-Token ist ein öffentlicher Build-Wert (nur `pk.`-Token einkompilieren, nie `sk.`) ·
F5 Generator-Lösung für Punkt 8 durfte erprobt werden · Q-24 Aufräumen nach X Tagen/Y Einträgen als Einstellung · Q-25 keine Tab-Obergrenze ·
Q-26/Q-27 Server-/Rechengrenzen bleiben vorerst · Streichungen nur im Handbuch und den arc-Dokumenten, **nie in `refactoring/ui/`**.

### 0.6 Schritt 3: Ergebnis und offene Fragen (Standard, falls keine Antwort)

Neue ADRs (alle Status Vorschlag, Details in `adr/README.md`): **0044** einheitlicher Lauf-Vertrag (`run` für jedes Tool, `JobTool`/`longRunning` entfallen, `RunController` je Tab, Fortschritt ab 500 ms, Lauf gehört dem Tab und überlebt den Tab-Wechsel, `runMode: auto|manual` mit Auto-Umschaltung; ersetzt ADR-0024/0034),
**0045** Ordner pro Tool (Regelfall wie heute, V5 mit `logic`+`ui`-Paket nur für Tools mit eigener View, Messspike S-14 offen), **0046** `ToolOutput` mit `copy` (exakt) und `display`, `CustomOutput`, **0047** `CustomBody.kind` input/output/full, `ToolViewBuilder`, `SymbolTableBody`,
**0048** Tool-zu-Tool-Navigation (Stapel je Tab, `OpenToolAction`, `opensTools`, Tab-Record `v2` mit `frames`), **0049** Tabs als Bottom-Sheet, Textvorschau (aus dem Snapshot, startet nie einen Lauf), QR nur bis `qrMaxBytes` (1.000, A-42), Menü als fünftes Ziel unten als Experiment, **0050** einheitlich `shared_preferences` (`WithCache`, Paket-Migration der Legacy-Schlüssel, `HistoryStore.add` ohne Voll-Reload, RecordStore/IndexedDB nur bei echtem `QuotaExceededError`).
Der Prototyp speichert und berechnet heute keine Tab-Vorschau (nur Titel und Kategorie-Symbol); beschlossen ist die Neuberechnung aus dem Snapshot für sichtbare Tabs. Die Behauptung „Tab-Wechsel bricht Jobs ab“ aus dem Handbuch ist zurückgenommen. Neue ANNAHMEN A-27 bis A-41 stehen in `offene-fragen.md`. Verifiziert per Skript: 537 Spec-IDs eindeutig.

Offene Fragen an die Maintainer:
1. **Q-30** Wann läuft Spike S-14 (Messung des V5-Workspace bei vielen Tools)? Standard: nach einem V5-Pilot oder bei mehr als etwa 15 `CustomBody`-Tools.
2. **Q-31 ENTSCHIEDEN:** QR-Grenze `qrMaxBytes` = 1.000 (A-42), nach Gerätetest anpassbar (harte Kapazität 2.953 aus Sekundärquellen).
3. **Q-32** Abbildung des Präfixes `flutter.` bei der Paket-Migration je Plattform? Standard: an echten 3.x-Daten prüfen, bevor alte Schlüssel gelöscht werden.
4. **Q-33 ENTSCHIEDEN: nein**, kein Zurückschalten auf live in der Sitzung (RUN-024).
5. Bestätigung der Schwellen 250 ms Debounce / 500 ms / 2 s (Startwerte, nicht kalibriert, A-27). Standard: übernehmen.

Entscheidungen der Maintainer zu Schritt 3: Lauf-Vertrag ohne `JobTool`, `runMode` auto/manual, Ordner pro Tool wie heute (Regelfall), Persistenz einheitlich `shared_preferences`: **bestätigt** (2026-12-07).
### 0.6a Frühere Entscheidungsvorlage zu Schritt 3 (erledigt, nur zur Nachvollziehbarkeit)

1. Ein Lauf-Vertrag für alle Tools, `JobTool` entfällt (ja).
2. **Run-Button (präzisiert, wartet auf Bestätigung):** Die Definition kennt `runMode: auto | manual` (Standard `auto`). `auto` = live mit 250 ms Debounce, jede neue Eingabe bricht den laufenden Lauf ab; ROT-13 u. ä. haben keinen Button. `manual` = Button von Anfang an, Ergebnis wird bei Eingabeänderung als veraltet markiert; für bekannte Rechner mit mehreren Sekunden. Sicherheitsnetz unter `auto`: Dauern zwei Läufe in Folge ≥ 500 ms oder einer ≥ 2 s (S-12-Startwerte), schaltet der Rahmen für diese Sitzung automatisch auf manuell. Tool-Autoren müssen bei einem langsamer gewordenen Algorithmus nichts ändern; `manual` ist nur ein Hinweis, kein Tool-Typ.
3. Ordner pro Tool (Punkt 8): (a) Regelfall wie heute (Tool-Ordner im Core, GUI als Daten, Spezial-Views in der App) und V5 nur für Tools mit eigener View; Messspike „zwei Pakete je Tool bei 800 Tools“ später. (b) V5 für alle sofort. **Empfehlung: (a).**
4. **Persistenz (Maintainer-Wunsch, 2026-12-02): keine Plattform-Unterscheidung, einheitlich `shared_preferences` hinter `KeyValueStore`.** Der `RecordStore`/IndexedDB-Vorschlag aus S-13 ruht und wird nur eingeführt, wenn in der Praxis ein `QuotaExceededError` auftritt (Auslöser). Einziges Argument dagegen: Web-localStorage ≈ 5 MB (≈ 5.000 Sätze à 1 KiB); mitigiert durch Aufräum-Einstellungen, typisierten Schreibfehler und `HistoryStore.add` ohne Voll-Reload (Index im Speicher). Zu klären: Wechsel von der Legacy-API `SharedPreferences.getInstance()` (soll laut pub.dev einmal deprecated werden) auf `SharedPreferencesWithCache`/`Async` (Schlüssel-Präfix `flutter.` und Migration prüfen). Android: Legacy-API schreibt eine einzige XML-Datei mit `fsync` je Schreibvorgang (Teilmessung in S-13 Teil C).

### 0.7 Bekannte offene Punkte

- `handbuch/nav.json` und `handbuch/README.md` führen veraltete Dateinamen (schon im Repo-Stand): in Schritt 7 aus `src/` neu erzeugen.
- Q-28 (S-13 ist erledigt, Eintrag schließen), Q-29 (reale Capability-Unterschiede, unverifiziert). `ErrorKind.capability` hat keinen Nutzer; Kommentar in `result.dart` nennt „Kamera“. `ErrorKind.limit`/`LimitKind.size` in Schritt 3 prüfen.
- Alter Linkfehler (schon vor R6): `anforderungen.md` verweist auf `handbuch/src/63-build-pipeline.md`, das es nicht gibt. In Schritt 7/8 mit dem Link-Check beheben.
- Verlauf-Zusammenfassung wird auf 80 Zeichen gekürzt (`tool_page.dart:171`), nur Titelanzeige.
- Punkte 1–24 der Fragenliste sind nur teilweise erledigt (Schritt 1/1b/2); der Rest siehe Tabelle 0.3 und [`umsetzungsplan.md`](umsetzungsplan.md).

## 1. Auftrag in einem Absatz

Entwurf einer neuen Architektur für GC Wizard 4.0 unter `refactoring/arc/`: ADRs, Spezifikation,
Zielbild, Handbuch (HTML) und ein lauffähiges Mini-Projekt. Der Bestand ist Referenz, kein Vorbild.
Schreiben ist **nur** unter `refactoring/arc/` erlaubt; `lib/`, `test/`, `refactoring/ui/`, `.git/`
und `AGENTS.md` bleiben unangetastet. Nicht committen.

## 2. Stand

| Runde | Ergebnis |
|---|---|
| 0 | [`bestand.md`](bestand.md), [`anforderungen.md`](anforderungen.md), [`ui-abgleich.md`](ui-abgleich.md), [`offene-fragen.md`](offene-fragen.md) |
| 1–2 | 41 ADRs (`adr/ADR-0001…0041`), [`stand-der-technik.md`](stand-der-technik.md) |
| 3 | [`zielbild.md`](zielbild.md) (Architektur-Freeze, Szenarien) |
| 4 | `spec/` – 464 Teil-A-Regeln + 74 UIX-Regeln |
| 6 | `prototype/` – 8 Tools, Server, Tests, Pipeline-Beispiel |
| 5 | `handbuch/` – 26 Kapitel, HTML-Ausgabe, Review abgenommen (Auflagen erfüllt) |
| 7 | **nicht begonnen** (Migration, nur auf Wunsch) |

**Verifikation (zuletzt grün):**

```
Kern 86 Tests · Server 22 · App 75 · flutter analyze sauber (ohne Unterdrückung, material_ui); Stand 2026-12-02 nach Review R6 Schritt 1, mit Flutter 3.50.1 / Dart 3.14.0 geprüft
Generator: 8 Tools, 1 Format, 48 Texte in 2 Sprachen, 1 Symboltabelle (--check grün)
HTML: 156 Seiten · 36 SVG-Diagramme · Hashes/Links/Struktur ok
```

## 3. Wichtige Entscheidungen (nicht neu aufrollen)

- **Pakete:** `gcw_core` (flutterfrei), `gcw_app`, `gcw_server`; Ports/Adapter, Composition Root.
- **Tool:** ein Ordner mit `definition.dart`, `model.dart`, `run.dart` (`createEntry()`), optional
  `codec.dart`, `settings.dart`, `l10n/en.arb`, `assets/`. Keine zentrale Registry.
- **Generator:** sammelt Tools (`run.dart`), Formatbeiträge (`contrib/coordinate_formats.dart`),
  Texte (`l10n/en.arb` + `l10n/app_<locale>.arb`) und Symboltabellen (`symbol_tables/*/data.dart`).
- **Codec (T5):** `codec: true` in der Definition, `CodecTool` (ADR-0042); Funktionen **in `run.dart`** (nachladbar);
  der Kern (`ToolEntry.runValues`) wählt; kein Runner, Modell ohne Modus.
- **Texte:** nur `en.arb` handgepflegt; Übersetzungen ausschließlich aus `app_<locale>.arb`
  (Crowdin), Katalog generiert, je Locale eine Datei (Zielbild).
- **Tests:** fallgetrieben, ein Test je Fall, neue/geänderte Tabellen typisiert (Records),
  Widgets mit `ValueVariant`; Bestand darf `Map`-Tabellen behalten (Q5/TEST-026–030).
- **Erweiterungen:** Beitragsarten A–D (Format, Folge, Decoder, eigenes Tool), ADR-0036.
- **Familien:** Tool-ID bleibt die Familie, `memberId` im Datensatz, Alias `<familie>_<member>`.
- **Jobs:** `Stream<JobEvent>`, Abbruch per `subscription.cancel()`, Server 202/GET/DELETE.
- **Secrets:** entfallen (ADR-0043): Alles, was Nutzer eingeben, ist öffentlich. Der Mapbox-Token ist ein öffentlicher Build-Wert (`--dart-define`). `SecretStore` ist aus dem Prototyp entfernt; höchstens eine Skizze für spätere Nutzer-API-Schlüssel.

## 4. Dateien, die du zuerst liest

1. `AGENTS.md` (Regeln, Budget, Abschluss-Check).
2. `refactoring/arc/README.md` (Stand, nächster Schritt).
3. `refactoring/arc/spec/README.md` (Landkarte: Thema → Datei → IDs).
4. `refactoring/arc/handbuch/README.md` (Kapitel, Konzeptabdeckung, Build).
5. Nur die Kapitel/ADRs, die dein Auftrag berührt.

## 5. Handbuch bauen

```bash
cd refactoring/arc
python handbuch/tool/build.py      # baut handbuch/html (Diagramme werden gecacht/gerendert)
python handbuch/tool/check.py      # Hashes, relative Links, Struktur
```

- Werkzeugkette **vom Maintainer bestätigt**: Python 3 (nur Standardbibliothek); Pygments für
  Syntaxhervorhebung (`pip install pygments`, optional – ohne bleibt der Code lesbar); Node/`npx` mit
  `@mermaid-js/mermaid-cli` **nur lokal** zum Neurendern, nicht in der CI.
- Einstieg: `handbuch/html/index.html`; Navigation: `handbuch/nav.json`.
- Screenshots: Hell/Dunkel-Paare aus `refactoring/ui/doc/handbuch/img/screens/`, eingebettet
  unter `handbuch/html/ui/`.
- Diagramme: `handbuch/html/diagrams/*.svg` mit `<!-- mermaid-sha256: … -->`. Alle 36 wurden am
  2026-12-01 mit der bestätigten Werkzeugkette vollständig neu gerendert (H1).
- Build-Artefakt ist `handbuch/html/`; Quellen sind `handbuch/src/*.md`.
- Das UI-Handbuch ist eine **unveränderte Kopie** (Rang 1); nur der Prototyp-Link wird auf die
  lokale Kopie umgeschrieben.

## 6. Prototyp

```bash
cd refactoring/arc/prototype
dart test packages/gcw_core
dart test packages/gcw_server
(cd packages/gcw_app && flutter test)   # zuvor einmal: cd packages/gcw_core && dart run tool/gen.dart  (erzeugt die .g.dart)
flutter analyze
cd packages/gcw_core && dart run tool/gen.dart --check
```

Bewusste Vereinfachungen (dokumentiert, nicht „reparieren“ ohne Auftrag):

- Rahmen-Texte liegen als Dart-Map in `gcw_app/lib/src/l10n.dart` (Abweichung von L10N-022).
- Texte: `englishTexts` immer geladen, andere Sprachen deferred über `loadTexts` (L10N-026 erfüllt, ADR-0042).
- Verlauf und App-Zwischenablage haben **keine feste Obergrenze**. Sie räumen nach X Tagen oder Y Einträgen auf; beides sind Einstellungen (0 = aus), siehe ADR-0043. Tabs werden als Records gespeichert (Vorschau ohne Tab ist umgesetzt). Keine Tab-Obergrenze.
- Kein `go_router`; Deeplinks werden über URL + `toolEntries` aufgelöst.
- Drei generierte Dateien: `format_registry.g.dart`, `tool_entries.g.dart` (eager, Server/Tests),
  `tool_summaries.g.dart` (deferred je Tool).

## 7. Offen

1. **H2 – Browser-Sicht:** Diagramme hell/dunkel, `foreignObject`-Beschriftungen in Chrome/Firefox/
   Safari, Theme-Umschaltung mit Screenshots, mobile Sidebar. Nur ein Mensch kann das beurteilen.
2. **Maintainer-Feedback** abwarten. Ohne Rückmeldung nichts ändern.
3. **iOS-Schemes/Associated Domains**: braucht macOS + Xcode, unter Windows nicht pr?fbar.
4. Optional Runde 7: Migrationsplan (`migration/`), Klassifikation, Pilotliste, DoD.
5. Reviewer-Session **nicht** weiter anfragen (Wunsch des Maintainers); das letzte Urteil steht in
   `review/opus-5.5-handbuch-2026-12-01.md` (§9 Nachprüfung: abgenommen, Auflagen erfüllt).

## 8. Arbeitsweise (Kurzfassung)

- Erst messen/suchen, dann lesen, dann schreiben; bestehende Dateien ergänzen statt neu schreiben.
- Jede Aussage belegen (Datei/Zeile/Befehl); Unsicheres als **unverifiziert** markieren.
- Keine neuen Abhängigkeiten ohne Q4-Checkliste (Maintainer, Pflege, Lizenz, Last, Ersetzbarkeit).
- IDs stabil lassen; Regeln nicht löschen, sondern `ENTFALLEN (siehe …)`.
- Länge nach Erklärbedarf, keine künstlichen Zeilenlimits.
- Am Ende: Tests, Generator-Check, `git status` (nur `refactoring/arc/`), keine temporären Ordner,
  keine laufenden Prozesse.

## 9. Externer Review (2026-12-01)

`review/review-extern.md` ist ausgewertet in `review/bewertung-review-extern.md`. Abgearbeitet:
Generator trennt Formate, Tool-Inhalte aus `src/`, gemeinsame ROT-13, Server 400/422, lokalisierte
Fehler/Tooltips, Suche über Titel, bessere Architekturtests, Handbuch-Korrekturen.

Zusätzlich umgesetzt: `FieldKind`-sealed, Generator-Policy (ADR-0040), Summary-Registry mit
Lazy Loading je Tool, Symboltabellen als Asset, Web-Flavors mit Speicher-Präfix, ADR-Index.

**Review R2** (`review/bewertung-review-extern-r2.md`): P0 erledigt (Format/Pipeline, ADR-0040,
stille Defaults, logikfreie Definitionen), P1 größtenteils (Tabs, Server, Assets, Doku).
P2: Tab-Zustand (`TabsController`) und Feld-Renderer-Registry umgesetzt, Server liefert `/openapi.json`.
**Offen:** iOS-Schemes (macOS/Xcode), ADR-Redaktion.

## 10. Nächster sinnvoller Schritt

Auf Feedback warten. Kommt es, zuerst [`README.md`](README.md) und diese Datei aktualisieren, dann die betroffene
Stelle in Spec/Handbuch ändern und erneut bauen/prüfen. Kein Vorarbeiten an Runde 7.

## 10. Stand nach Review Runde 3 (2026-12-01)

- Korrekturen: ADR-0041; neue Regeln TOOL-041/042, STATE-033, EXT-037, BUILD-026, DEP-018, CHK-041;
  präzisiert UIX-KIT-015, L10N-002, CHK-007/012/024 (Protokoll in [`spec/README.md`](spec/README.md)).
- Handbuch neu gebaut: neue Kapitel `01-rundgang`, `02-prototyp`; Screenshot-Kurzschrift
  `!shot[proto](…)` in `handbuch/tool/build.py`; Prototyp-Bilder in `handbuch/assets/img/proto/`.
- Screenshots neu erzeugen: Web-Build (`flutter build web --no-web-resources-cdn`), lokaler Server
  mit Rewrite auf `index.html`, Chrome headless über das DevTools-Protokoll (Skript lag in einem
  temporären Ordner und ist gelöscht; Vorgehen in [`handbuch/README.md`](handbuch/README.md) beschrieben).
- Offen: iOS, Pipeline-Lauf auf Codeberg, `ToolPage`/`server.dart` schneiden, Symboltabellen-Ordner.

## 11. Nachtrag Review R6

Ist in Abschnitt 0 aufgegangen. Abschnitte 1 bis 10 beschreiben den Stand vor Review R6 und gelten weiter, soweit Abschnitt 0 nicht widerspricht.

**Korrektur zu 5a (R6-1, Maintainer-Klarstellung):** Ab 600 dp hat jede Tool-Zeile eine eigene **Aktionsspalte** mit sichtbaren Knöpfen (In neuem Tab öffnen, Favorit) statt ⋮ oder Langdruck; kompakt bleibt der Langdruck mit Sheet. Datei `gcw_app/lib/src/tool_tile.dart`, Test `tool_tile_test.dart` („breit: Aktionen als offene Spalte“). analyze sauber, App 163 Tests grün. Spec/ADR/Handbuch (Begriff „Seitenmenü“ → „Aktionsspalte“, Schritt 7) noch nachzuziehen.

**Vorgabe Maintainer (nach Schritt 6):** Alle neuen Konzepte und Prototyp-Änderungen (Schritte 4 bis 6, Aktionsspalte, Lauf-Vertrag, Tool→Tool, Tabs-Sheet, Views, Persistenz, Architekturtests) werden in Schritt 7/8 adäquat in Spec, ADR-Nachträgen und Handbuch dokumentiert, **mit Screenshots**, wo sinnvoll (Web-Build, Aufnahme gesteuert aus dem Prototyp). Zusätzlich offen: Handbuch-Links reparieren (`nav.json`, Kapitelnummern), Kapitel 90 um Konzept „Weg von Änderung zu Artefakt“ und R6-Änderungen ergänzen.

**Offene-Punkte-Prüfung (nach Schritt 6), Entscheidung Maintainer zu Punkt 2:** Für Symboltabellen gibt es keinen Server-Weg (bleiben `omitted`, ADR-0030); Bild-Erzeugung (`encodeHook` malt ein Bild) braucht daher **keine** Serverabfrage und liegt in der UI-Schicht, der Kern bleibt flutterfrei und liefert nur Daten (Code, Name, Bild-Referenz). Vorgeschlagener Schritt 6b (wartet auf Freigabe): (1) generierte, deferred `custom_views.g.dart` statt handgeschriebener Map (T1/T2/P4), (2) Symboltabellen-Vertrag Daten im Kern/Malen in der UI, (3) Datei/Bild-Spike mit `AssetRef` (NAV-029, A-37), (4) Server führt Tools in `Isolate` aus (Abbruch CPU-lastiger Läufe), (5) `RunPartial`/`Stream<RunEvent>` belegen oder streichen (A-29). Prüfpunkte statt Umbau: Q-32/S-13 Gerätemessung, TEST-036 Web, iOS unverifiziert, Deeplink-Hosting, Suche-Widerspruch README vs L10N-012, Verlauf 50/1000/unbegrenzt vereinheitlichen.

**Schritt 8b erledigt:** Tab-Vorschau übersetzt Textschlüssel in der App (`translatePreviewKeys` in `tabs_sheet.dart`, Kern unverändert; NAV-031 um einen Satz ergänzt; Widget-Test ergänzt). Dialogtitel im Titelstil (`dialogTheme.titleTextStyle` in `theme.dart`, Ursache: M3-Dialogtitel = `headlineSmall` = Festbreite). `proto-tab-copy` neu (Szene `tab_copy`, Key `copy_tab`, Bildunterschrift Kap. 08 angepasst); `tabs-sheet-handy/-tiefe`, `teilen-dialog-qr`, `proto-tabs-sheet` hell/dunkel neu. Analyze 0, Kern 266, App 191, `relink.py` 0, `build/web` = Normalbuild.

**ÜBERGABE (Sitzungsende, Credits erschöpft) – hier weitermachen:**
- **Fertig:** Schritte 0–8c. Letzter bestätigter Stand: analyze sauber, Generator `--check` grün, Tests Kern 266, Server 50, App 191 grün; Web-Builds normal/gold/nightly ok; Server-Binary ok; Handbuch gebaut (`build.py`, mermaid-cli 12.2.0 über Edge), `check.py` und `check_html.py` ohne Befund. Danach nur noch eine Änderung: Übersicht 1 in `handbuch/src/10-architektur.md` §1a (Kanten auf Paketebene gebündelt), neu gebaut und geprüft, ohne Befund.
- **Abgebrochen: Schritt 8d (Abnahme)**. Weder der Abschnitt „Abnahme R6“ in `umsetzungplan.md` noch ein Testlauf nach 8c sind entstanden. Erledigen: (1) Tabelle R6-Punkt 1–24+X → Entscheidung (ADR/Spec) → Beleg Prototyp → Handbuchkapitel → Status, jede Zeile per grep belegen; (2) Gesamtlauf: `flutter pub get`, `gen.dart --check`, `flutter analyze`, `dart format --set-exit-if-changed` (Pfade aus `.woodpecker.yml`), `dart test packages/gcw_core`, `dart test packages/gcw_server`, `flutter test` (gcw_app), `flutter build web`, Server `/health`, `/tools`, ROT-13, Division durch 0; (3) Handbuch neu bauen und prüfen; (4) `refactoring/arc/README.md` „Stand/Nächster Schritt“ aktualisieren; (5) Abschluss-Check 2.4.
- **Umgebung:** `$env:PATH="$env:USERPROFILE\dev\node;$env:USERPROFILE\dev\flutter\bin;$env:PATH"; $env:CI='true'; $env:FLUTTER_SUPPRESS_ANALYTICS='true'; $env:PUPPETEER_SKIP_DOWNLOAD='true'; $env:PUPPETEER_EXECUTABLE_PATH='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'`. Node v26.14.0 (LTS, SHA256 geprüft) liegt in `C:\Users\MarkLorenz\dev\node`. Handbuch bauen aus `refactoring/arc`: `python handbuch/tool/build.py`, dann `check.py`, `check_html.py`.
- **Offen für die Maintainer:** (a) `C:\workspace\GCWizard\test\run_area_test.dart` im Projekt-Root ist ein Artefakt eines Agenten (Löschen war dem Agenten blockiert) und muss von Hand gelöscht werden; (b) Q-30 (Spike S-14, erst bei Bedarf), Q-32 (Legacy-Migration `flutter.` auf echten Geräten), Android/iOS-Gerätetests, Web-Test TEST-036 (kein Chrome), QR-Lesbarkeit auf Gerät (A-42), Menü als fünftes Ziel auf Gerät (A-38), Pipeline nie auf Codeberg gelaufen (O-18); (c) Prototyp-Grenzen: Dateiauswahl nur als `FilePickerPort`-Fake, QR wird nicht gezeichnet, `ErrorCenter` nur Zielbild, Tool→Tool nur Buchstabenwerte→ROT-13.
- **Warnung für Agenten:** Mehrfach entstanden Zeichenschäden (E→i, S→t, Steuerzeichen statt f/a/t) durch Skripte, die Text über PowerShell und Python ersetzten. Markdown nur mit Editier-Tools ändern. Alias `R` in PowerShell meiden. Bei flutter-stderr `cmd /c "… 2>&1"` verwenden.
