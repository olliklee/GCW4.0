# 09 · Build-Varianten, Web und Server

Status: Entwurf (Runde 4) · Datum: 2026-12-01 · Betrifft: P1, P2, P4

## 1. Varianten

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| BUILD-001 | Es MÜSSEN die Flavors `normal`, `gold`, `nightly` existieren. | P1, Q-03 | `build_config_test.dart` |
| BUILD-002 | Die App-IDs MÜSSEN `de.sman42.gc_wizard`, `de.sman42.gc_wizard_gold`, `de.sman42.gc_wizard_nightly` sein. | P1, Q-03 | `build_config_test.dart` |
| BUILD-003 | Name, Logo, App-ID und Kanal MÜSSEN über native Flavor-Ressourcen und `appFlavor` gesetzt werden; `--dart-define` liefert nur `BASE_URL`, nie `CHANNEL`. | P1, ADR-0022 | `build_config_test.dart` |
| BUILD-004 | Ein Variantenwechsel darf keine Quellcode- oder Bildänderung erfordern. | P1 | Review |
| BUILD-005 | Varianten MÜSSEN getrennte Speicherbereiche haben; im Web gilt ein Präfix je Kanal. | P1, Q-03 | `storage_test.dart` |

## 2. Server

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| BUILD-006 | `gcw_server` MUSS ausschließlich von `gcw_core` abhängen, nie von `gcw_app` oder Flutter. | P2, ADR-0002 | `imports_test.dart` |
| BUILD-007 | Die API MUSS `GET /health`, `GET /tools`, `GET /tools/<id>`, `POST /tools/<id>` (`200` oder `202`, RUN-028), `GET /jobs/<id>`, `DELETE /jobs/<id>`, `GET /openapi.json` anbieten. | P2, ADR-0010, ADR-0034 | `api_test.dart` |
| BUILD-008 | Das Eingabeschema MUSS aus den `FieldSpec`s abgeleitet werden: Typ je Feldart, `required` = Felder ohne `defaultValue`, `default`, `minimum`/`maximum`, Enums für Optionen, Einheiten, Alphabete, `member`, `format`, `mode`. | P2, ADR-0042 | `api_test.dart` (OpenAPI-Feldarten) |
| BUILD-009 | Das Ausgabeschema MUSS aus `ToolOutput` abgeleitet werden (Text, Zahl, Tabelle, Koordinate, Liste, Bytes). | P2, ADR-0020 | `schema_test.dart` |
| BUILD-010 | Fehler MÜSSEN als `application/problem+json` mit `type`, `title`, `code`, `fields` geliefert werden. | Q1, P2 | `api_error_test.dart` |
| BUILD-011 | Nur **exponierte** Tools sind Teil der API; `omitted` Tools liefern **404**, keinen 501. Symboltabellen, Karte, Painter und Dateien sind standardmäßig omitted. | P2, ADR-0030 | `schema_test.dart` |
| BUILD-012 | ENTFALLEN (siehe RUN-028, BUILD-028): kein `longRunning`; Lauf `200` oder `202`. | Q-02, ADR-0044 | – |
| BUILD-013 | Konfiguration MUSS über `HOST`, `PORT`, `GCW_RUN_SYNC_MS`, `GCW_LOG_LEVEL`, `GCW_ASSET_ROOT`, `GCW_JOB_MAX`, `GCW_JOB_TTL_MS`, `GCW_JOB_TIMEOUT_MS` (und `GCW_MAX_BODY_BYTES`, BUILD-030, `GCW_ISOLATE`, BUILD-031) erfolgen. | P2, ADR-0021, ADR-0034 | `config_test.dart` |
| BUILD-014 | Authentifizierung und Rate-Limits sind nicht Teil des Auftrags; der Server DARF NICHT öffentlich betrieben werden. | A-05 | Review |
| BUILD-015 | OpenAPI MUSS aus demselben Schema erzeugt werden wie die Endpunkte. | P2 | `openapi_test.dart` |

## 3. Web

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| BUILD-016 | Der Web-Build MUSS als **JS-Build** (`flutter build web`) erzeugt werden, weil nur dort `deferred` echte Teildateien liefert (S-3). Ein **Wasm-Build** KANN zusätzlich erzeugt werden; er bündelt alle `deferred`-Module in `main.dart.wasm` und gilt nicht als Lazy-Loading-Beleg. | P4, ADR-0005, S-3 | Build-Befehl |
| BUILD-017 | Tool-Module MÜSSEN `deferred` und erst beim Öffnen über `loadTool(id)` geladen werden; die Granularität (Modul/Kategorie) ist ein Generator-Schalter. | P4, A12 | `bundle_report` |
| BUILD-018 | Es MUSS einen Bundle-Report geben, der Startgröße und Ladezeit dokumentiert. | P4 | `bundle_report` |
| BUILD-019 | Die Web-Ausgabe MUSS `/tool/*` auf `index.html` rewriten und einen konfigurierbaren Basis-Pfad (`--base-href`) unterstützen (Hosting-Dokumentation). | P3/P4 | Betrieb, `web_test.dart` |
| BUILD-020 | Der Web-Speicher MUSS je Kanal ein Präfix nutzen (`normal/`, `gold/`, `nightly/`), damit Varianten auf derselben Origin getrennt bleiben. | P1, ADR-0022 | `storage_test.dart` |
| BUILD-021 | `appFlavor` MUSS die Quelle des Kanals sein; ein zweites `CHANNEL` aus `dart-define` ist unzulässig. Einzige Ausnahme ist Web (kein `--flavor`): dort `--dart-define=APP_FLAVOR=<kanal>`, nur als Rückfall, wenn `appFlavor` `null` ist. | P1, ADR-0022 | `build_config_test.dart` |
| BUILD-022 | `Bytes`-Ausgaben dürfen im Server nur bei explizit `exposed` Tools auftreten und haben keine Größenobergrenze (ADR-0043); streaming-Dateien sind `omitted` (404). | P2, ADR-0020, ADR-0030, ADR-0043 | `api_test.dart` |
| BUILD-023 | Der Mapbox-Token ist ein **öffentlicher** Client-Token und MUSS per Build-Konfiguration (`--dart-define`) einkompiliert werden; er liegt nicht im Repo, wird nicht exportiert und nicht in den Einstellungen gespeichert. Es DARF nur ein öffentlicher Token (`pk.`) einkompiliert werden, ein geheimer (`sk.`) NIE. Ohne Token bleibt OSM. | P4, ADR-0013, ADR-0043 | `config_test.dart` |
| BUILD-024 | `ToolDefinition.server` MUSS `exposed` oder `omitted` sein (TOOL-007); im Zielbild trägt `omitted` einen Grund-Schlüssel. | P2, ADR-0030 | `api_test.dart` |
| BUILD-025 | `GET /tools` und `GET /openapi.json` MÜSSEN nur exponierte Tools enthalten. | P2, ADR-0030 | `api_test.dart` |
| BUILD-026 | `GET /openapi.json` MUSS je exponiertem Tool das Eingabe-Schema (`required`, Enums für `member`/`format`/Optionen, `additionalProperties: false`), das Ausgabe-Schema (`ToolOutput` als `oneOf`) und die Fehlerantworten (`400`, `422`, `504` als problem+json) enthalten; `POST /tools/<id>` beschreibt `200` und `202` (RUN-028), dazu `/jobs/{id}`; einen eigenen Pfad `/tools/<id>/jobs` gibt es nicht. | P2, ADR-0041 | `api_test.dart` (OpenAPI) |
| BUILD-027 | Der Server MUSS ohne globalen Zustand gebaut sein: `ServerConfig` (Umgebung) → `GcwApi` (Routen) mit eigener `JobRegistry`; je Rolle eine Datei (`config`, `jobs`, `json`, `openapi`). Er DARF keine Tool-spezifische Zeile enthalten. | P2, SOLID-S, ADR-0042 | Review, `api_test.dart` |

## 4. Befehle

| Zweck | Befehl |
|---|---|
| Pakete/Texte | `dart pub get` (Workspace), `dart run tool/gen.dart text` |
| Format | `dart format lib test -l 120` |
| Analyse | `dart analyze packages/gcw_core packages/gcw_server`; `flutter analyze` (App) |
| Tests Kern/Server | `dart test` in `packages/gcw_core` bzw. `packages/gcw_server` |
| Tests App | `flutter test` in `packages/gcw_app` |
| Web | `flutter build web` (Primär, Code-Splitting); optional zusätzlich `flutter build web --wasm` |
| Server | `dart run packages/gcw_server/bin/server.dart` |
| Varianten | `flutter build apk --flavor gold` (Kanal kommt aus `appFlavor`) |

## 5. R6 Schritt 3: Lauf im Server (ADR-0044)

| ID | Regel | Bezug | Prüfweg |
|---|---|---|---|
| BUILD-028 | Der Server MUSS zusätzlich `GCW_RUN_SYNC_MS` (Standard 500, A-28) kennen; Streaming (SSE) bleibt unzulässig. Das Verhalten `200`/`202` regelt RUN-028/029. | P2, ADR-0044 | `config_test.dart`, `api_run_test.dart` |
| BUILD-029 | Das Dateifeld (TOOL-054) MUSS im Server als JSON-Objekt `{"name","data"(Base64),"mime"?}` angenommen werden; kein `multipart`, kein Streaming. Fehler: kaputtes Base64 oder fehlende Teile `422 error_field_type`, unaufgelöster Verweis `422 error_file_gone`, Datei über `maxBytes` `413 error_file_too_large` (`ErrorKind.limit` mit `LimitKind.size` MUSS auf 413 abgebildet werden, Zeitlimits bleiben 504). Das OpenAPI-Schema MUSS das Dateifeld als Objekt mit `format: byte` beschreiben und `413` je Tool nennen. | P2, Q1, ADR-0052, A-48 | `files_api_test.dart`, `api_test.dart` |
| BUILD-030 | Der Server MUSS die Größe des Anfrage-Bodys begrenzen: `GCW_MAX_BODY_BYTES` (Standard 2 097 152). Ein größerer Body MUSS mit `413 payload_too_large` beantwortet werden; der Rest MUSS gelesen und verworfen werden (nicht gehalten), damit der Client die Antwort sieht. Der Server MUSS danach weiter antworten. | P2, ADR-0052 | `files_api_test.dart` („Body über maxBodyBytes“) |
| BUILD-031 | Der Server MUSS `GCW_ISOLATE` kennen (Standard **an**; `0`, `false` oder `off`, Groß-/Kleinschreibung egal, schalten ab). An: Tool-Läufe im eigenen Isolate (RUN-034/035). Aus: Läufe im Server-Isolate, Abbruch nur kooperativ (RUN-009, RUN-037); der Betreiber MUSS wissen, dass dann ein Tool ohne `checkpoint()` den Server blockiert. `ServerConfig.useIsolate` MUSS den Wert tragen. | P2, ADR-0053 | `isolate_test.dart` („GCW_ISOLATE …“, „ohne Isolate …“) |
