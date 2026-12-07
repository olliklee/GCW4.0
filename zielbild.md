# Zielbild GC Wizard 4.0

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (Runde 5.2, Freeze) · Datum: 2026-12-01 · Betrifft: alle

Das Zielbild fasst ADR-0001…0040 zusammen. Es ersetzt die ADRs nicht; bei Widerspruch gilt das ADR.
Die UI-Spezifikation `refactoring/ui/` bleibt für alles Sichtbare führend (Q-01).

## 1. Leitbild

GC Wizard 4.0 ist **ein flutterfreier Kern** (Tools, Logik, Zustand, Texte, Assets) mit **zwei
Ausgaben**: einer Flutter-App (Android, iOS, Web) und einem REST-Server. Ein Tool ist ein Ordner;
die Registry wird daraus erzeugt. Die GUI ist ein austauschbarer Rahmen über einem Datenmodell, nicht
Teil der Tool-Logik.

## 2. Schichten und Pakete

```mermaid
flowchart TD
%% caption: Schichten und Pakete: Abhängigkeiten zeigen nur nach innen.
  subgraph APP[gcw_app - Flutter]
    A1[app: Bootstrap, Router, Rahmen, Tabs]
    A2[Ordner ui_kit/: Gcw-Widgets]
    A3[platform: Adapter]
    A4[tools: nur CustomBody-Views]
  end
  subgraph CORE[gcw_core - reines Dart]
    C1[tool: Definition, Model, Form]
    C2[logic: Parser, Rechner, Formate]
    C3[core: Result, Storage, Clipboard, Jobs]
    C4[assets + l10n + generated]
  end
  subgraph SRV[gcw_server - reines Dart]
    S1[bin/server.dart]
    S2[REST-Schema]
  end
  APP --> CORE
  SRV --> CORE
```

Abhängigkeitsregel: `app → core`, `server → core`, `ui_kit → core`, `platform → core` (`ui_kit`, `app`, `platform` sind Ordner in `gcw_app`, **keine** eigenen Dart-Pakete; `ui_kit` = `gcw_app/lib/src/ui_kit/` im Prototyp, `lib/ui_kit/<kategorie>/` im Zielbild). Kein Pfeil
zeigt von `core` nach `app`/`server`; `core` importiert kein Flutter, kein `dart:ui`, kein `dart:io`
(ADR-0002).

## 3. Tool-Lebenszyklus

```mermaid
sequenceDiagram
%% caption: Lebenszyklus eines Tools: Definition, Laufzeit, Freigabe.
  participant Link as Link/Router
  participant Host as ToolHost
  participant Model as ToolModel
  participant Store as Repositories
  participant Hist as Verlauf
  Link->>Host: toolId + Snapshot
  Host->>Model: createModel()
  Host->>Store: letzten Stand laden
  Store-->>Model: Snapshot anwenden
  Model-->>Host: onChanged
  Host->>Store: speichern (entprellt)
  Host->>Hist: leave/close
```

Ein Tool öffnet **ohne** Tab (D16); „Fortsetzen" lädt den letzten Stand. Tabs entstehen nur auf
Wunsch. Zwei Tabs desselben Tools sind unabhängig; Werte werden einmalig kopiert, nie synchronisiert
(Q-05). Der Verlauf ist der gemeinsame Punkt. Die Ausführung ist
`ToolEntry.run(model, ctx)` (ADR-0024; ein Lauf-Vertrag für jedes Tool nach ADR-0044, Fortschritt über `ctx`); der Host
rendert die Ausgabe (ADR-0020, Runner ADR-0028).

## 4. Registrierung und Build

```mermaid
flowchart LR
%% caption: Registrierung und Build: Ordner werden zu generierten Dateien.
  D[tools/.../definition.dart] --> G1[gen: entries]
  G1 --> E[tool_entries.g.dart]
  E --> R[ToolRegistry]
  D --> G2[gen: text]
  G2 --> ARB[app_en.arb]
  AS[tools/.../assets/] --> G3[gen: assets]
  G3 --> P[pubspec-Block]
  F[tools/.../family.dart] --> G4[gen: families]
  G4 --> FG[families.g.dart]
  R --> G5[gen: runners]
  G5 --> TR[tool_runners.g.dart, deferred]
  D --> G6[gen: server]
  G6 --> SC[server_catalog.g.dart]
```

Die erzeugten Dateien werden **nicht** eingecheckt; Setup und Pipeline erzeugen sie vor Analyse und Tests (ADR-0040). Kein CSV-Master, keine
handgeschriebene Registry (ADR-0003). Rollen der Dateien: TOOL-031.

## 5. Zustand und Speicher

```mermaid
classDiagram
%% caption: Zustand und Speicher: Records, Tabs und Verlauf.
  class ToolModel {
    +snapshot()
    +isPristine
  }
  class ToolField {
    +id
    +type
    +value
  }
  class ToolHost {
    +attach()
    +flush()
  }
  class TabsController {
    +open()
    +copy()
    +close()
  }
  class Repositories {
    +settings
    +toolState
    +history
    +tabs
  }
  ToolModel "1" --> "*" ToolField
  ToolHost --> ToolModel
  ToolHost --> Repositories
  TabsController --> Repositories
```

Records sind typisiert, versioniert und **einzeln** gespeichert (`v1/…`, ADR-0004). SQLite bleibt vertagt (D8).

## 6. Navigation, Links, Web

```mermaid
flowchart LR
%% caption: Navigation, Links und Web: Routen, Tabs und Auslieferung.
  URL["Pfad-URL /tool/id?feld=wert"] --> Router[go_router]
  Router --> Tool[ToolHost]
  Tool --> Tabs[TabsController]
  AppLink[App Link / Universal Link] --> Router
  Router --> NotFound[404 mit Suche]
```

`go_router` liegt nur in der App; Pfad-URLs, alte Hash-Links werden umgeleitet. `web/` ist versioniert,
der Web-Build ist JS (Code-Splitting; Wasm optional ohne Splitting), `deferred` je Tool-Modul. App Links brauchen `assetlinks.json` und
`apple-app-site-association` auf dem Host (ADR-0005).

## 7. Server

```mermaid
sequenceDiagram
%% caption: Server: Anfrage, Kern und Antwort als Ereignisstrom.
  participant C as Client
  participant S as gcw_server
  participant Reg as ToolRegistry
  participant L as logic
  C->>S: POST /tools/{id}
  S->>Reg: byId
  Reg-->>S: Definition + Schema
  S->>L: run(model, ctx)
  L-->>S: Result
  alt Ok
    S-->>C: 200 JSON
  else Err
    S-->>C: 4xx/5xx problem+json
  end
```

Schemafähige Tools sind erreichbar; der Server führt einen **kuratierten Katalog** (ADR-0030):
Symboltabellen, Karte, Painter und Dateien sind `omitted` und tauchen nicht auf (404, kein 501).
Kein Auth, kein Betrieb (A-05); Zeitlimit je Lauf 30 s (RUN-019). Die Ausführung ist
`ToolEntry.run(model, ctx)`, das Ergebnis `ToolOutput`; das REST-Schema entsteht aus
`describe()` und `ToolOutput` (ADR-0020/0024).

**Lange Läufe (ADR-0044, ADR-0053):** Es gibt keine eigene Tool-Art. Jeder Lauf läuft im Server im eigenen Isolate; überschreitet er `GCW_RUN_SYNC_MS` (Standard 500), antwortet `POST /tools/{id}` mit `202` und der Lauf wird zum Job:
```mermaid
sequenceDiagram
%% caption: Lange Läufe: Job im Isolate mit Fortschritt und Abbruch.
  participant C as Client
  participant S as gcw_server
  participant J as JobRegistry
  participant R as Tool-Lauf (Isolate)
  C->>S: POST /tools/{id}
  S->>J: create(input)
  J->>R: spawn(run)
  S-->>C: 202 {id, statusUrl}
  C->>S: GET /jobs/{id}
  S->>J: status()
  J-->>S: running, done/total
  S-->>C: 200 {state, done, total}
  C->>S: DELETE /jobs/{id}
  S->>R: kill
  S-->>C: 200 {state: cancelled}
```

Der Job-Zustand ist `running`/`done`/`failed`/`cancelled`; `DELETE` auf einem beendeten Job liefert
**409** (S-10). Die Registry ist RAM-basiert (A-22), 2 gleichzeitige Jobs, TTL 10 min.

## 8. Qualitätsleitplanken

| Bereich | Regel | ADR |
|---|---|---|
| Fehler | `Result`/`AppException`; UI entscheidet; globaler Fang; Opt-in-Bericht | 0007 |
| i18n | ARB-Fragment im Tool-Ordner + Commons; Generator; fehlend in `en` = Build-Fehler | 0008 |
| Tests | Unit, Contract, `pumpTool`-Smoke je Tool, Architektur, Integration | 0009 |
| Abhängigkeiten | Bordmittel zuerst, Lockfile, Wrapper, Lizenzprüfung, Audit | 0011, 0027 |
| UI | ein Rahmen, `ToolBody`-Varianten, `ui_kit`, Tokens/Metrics | 0006, 0033 |
| Architektur | Importregeln, keine Zyklen, `core` flutterfrei | 0002 |

## 8.1 Build-Pipeline

```mermaid
flowchart LR
%% caption: Build-Pipeline: Stufen von Generate bis Release.
  PR[Pull Request] --> G[Generate --check]
  G --> V[Verify]
  V --> T[Test]
  T --> B[Build Web/Server/Android]
  M[Main] --> B
  B --> A[Artefakte]
  TAG[Tag] --> R[Release: AAB x3, iOS]
```

Die Pipeline ist **Pflicht** (ADR-0023, CI-001–024): PRs erzeugen die Registry, prüfen Format, Analyse und
Tests; Main baut Web, Server und Android; Tags erzeugen die Release-Artefakte. Ohne sie sind
Generatorlauf, 1.056 Smoke-Tests und drei Varianten nicht durchsetzbar. Der Prototyp baut
dieselben Stages und ist der Live-Beleg.

## 9. Szenarien: welche Dateien angefasst werden

Sollwert bei Erweiterungen: **nur der Tool-Ordner** (plus dessen Assets/Texte) und generierte Dateien.
`G` = Generator läuft, kein Handedit.

| Nr. | Szenario | Ablauf | Angefasste Dateien |
|---|---|---|---|
| 1 | Neues Encode/Decode-Tool (ROT-13) | Ordner anlegen, `codec: true`, `CodecTool` mit `encode`/`decode`, Texte, Test | `gcw_core/lib/tools/crypto/rotation_rot13/{definition,model,run}.dart`, `l10n/en.arb` (+ optional `logic/`); `G`: `tool_summaries.g.dart`, `tool_entries.g.dart`, `texts*.g.dart`; Test |
| 2 | Neue Symboltabelle mit Bildern | Datenordner + Texte; Generator erzeugt Definition | `gcw_core/.../symbol_tables/<key>/{config.file,<key>.zip,logo.png,l10n/en.arb}`; `G`: `symbol_tables.g.dart`, `pubspec`-Block; Test |
| 3 | Neue Zahlenfolge (n-te Zahl, Vorkommen) | eine `Choice`-Zeile + eine `SequenceFunction`; beide Abfragen kommen aus dem Familienvertrag | `gcw_core/lib/tools/numbers/number_sequences/{members_data.dart,members.dart,l10n/en.arb}`; kein `G` nötig außer Texten; Test-Zeile |
| 4 | Neues Koordinatenformat | Parser/Formatter + Feldtyp; keine tool-eigene View | `gcw_core/lib/tools/coords/coordinate_format/contrib/coordinate_formats.dart` (Typen in `src/coords_types.dart`); Format als `FormBody`-Feldtyp; eine neue UI nur als deklarierte Ausnahme (`13-ui-delta`); `G`: Format-Registry; Test |
| 5 | Neuer Multitool-Eintrag | eine `Choice`-Zeile + eine `Decoder`-Funktion | `gcw_core/lib/tools/crypto/multi_tool/{members_data.dart,members.dart,l10n/en.arb}`; Konsistenztest prüft beide Seiten |
| 6 | Zweite Sprache / Übersetzung ändern | Quelle `en.arb` ändern oder Crowdin-Download | `.../tools/<tool>/l10n/en.arb` bzw. `core/l10n/common_en.arb`; `G`: `app_en.arb` + Katalog; `app_<locale>.arb` (Crowdin); `ios/Runner/Info.plist` (`CFBundleLocalizations`, generiert/getestet); Test |
| 7 | Tool in zwei Tabs, Eingaben übernehmen, Neustart | öffnen, kopieren, Quelle ändern, neu starten | keine neuen Dateien: `gcw_app/lib/app/tabs/tabs_controller.dart`, `app/tool/tool_host.dart`, `core/storage/tabs_repository.dart`; Test |
| 8 | Logikfehler / Widget-Fehler | `Err` zurückgeben; UI zeigt Hinweis/Dialog; globaler Fang | **geändert:** `.../logic/<tool>.dart`; **beteiligt (unverändert):** `gcw_app/.../gcw_error_view.dart`, `error_center.dart`; Tests |
| 9 | Deeplink Browser + installierte App | Link parsen, Tool vorfüllen, App öffnet | `gcw_app/lib/app/router/routes.dart`, `app/links/deeplink.dart`; `android/.../AndroidManifest.xml`; `ios/Runner/Runner.entitlements`; Hosting: `/.well-known/assetlinks.json`, `apple-app-site-association`; Test |
| 10 | Gold-/Nightly-Build | Flavor wählen; Name/Logo/ID aus Ressourcen | `android/app/build.gradle.kts`; `ios/Flutter/*.xcconfig` + Schemes; `assets/logo/*`; `.woodpecker.yml`; kein Tool-Ordner, kein `dart-define` |
| 11 | REST-Aufruf einer Logikfunktion | Schema lesen, POST, Ergebnis/Fehler, CI-Build | `gcw_server/bin/server.dart`, `lib/api/{routes,schema,errors}.dart`; `gcw_core`-Definition; `.woodpecker.yml` (Server-Binary); Test |
| 12 | UI-Test für ein Tool | `pumpTool` + `enter`/`run`; der generische Test deckt jedes neue Tool ohne Code ab | `gcw_app/test/field_renderer_test.dart` (ein `testWidgets`), Harness `test/support/pump.dart`; keine Produktionsdatei |
| 13 | Rahmen/Theme tauschen | nur App-Rahmen/Kit ändern | `gcw_app/lib/app/frame/*`, `ui_kit/theme/*`; **kein** `tools/`-Ordner; Golden-/Layout-Test |
| 14 | Externe Lib austauschen | nur Adapter ersetzen | `gcw_app/lib/platform/<bereich>/<adapter>.dart`; Fake im Test; kein Tool-Ordner |
| 15 | Neue Einheit oder Einheitenkategorie | eine `UnitInfo`-Zeile bzw. ein `UnitCategory`-Eintrag (factor, offset) | `tools/<irgendein Tool>/contrib/unit_categories.dart`, `l10n/en.arb`; `G`: `unit_registry.g.dart`; jedes Tool mit `UnitFieldKind` bietet sie an |
| 16 | Neue Konstante | ein `ConstantInfo`-Datensatz | `tools/<Tool>/contrib/constants.dart`, `l10n/en.arb`; `G`: `constant_registry.g.dart` |
| 17 | Neues Alphabet | ein `AlphabetInfo`-Datensatz | `tools/<Tool>/contrib/alphabets.dart`, `l10n/en.arb`; `G`: `alphabet_registry.g.dart`; jedes Tool mit `AlphabetFieldKind` bietet es an |

Szenario 9 ist ein Pfad-Sonderfall: Der Host muss `/.well-known/…` liefern und `/tool/*` auf
`index.html` rewriten; beides ist Betrieb, nicht Tool-Code.

## 10. Freeze

Eingefroren (Spikes S-1…S-10 bestanden, Freigabe durch die Maintainer vorausgesetzt; ADR-0035 ist Vorschlag): Paketgrenze und Schichten (ADR-0002),
Tool-Ordner/Generator/Assets (0003), IDs/Zustand/Persistenz (0004), Navigation/Links/Web (0005),
UI-Rahmen/Body-Varianten (0006/0033), Fehler (0007), i18n/Suche (0008), Tests (0009), Varianten/Server (0010),
Abhängigkeitspolicy (0011), die Spezialkomponenten (0012–0018), Textkatalog (0019), Ausgabe (0020),
Kern-Infrastruktur (0021), native Varianten (0022), Build-Pipeline (0023), async/Jobs (0024/0034),
Symboltabellen-Ausgabe (0025), Tool-Begriff/Shared-Code (0026), reproduzierbare Abhängigkeiten (0027),
Metadaten/Runner (0028), Subroutes (0029), Server-Katalog (0030), Mehrsprachigkeit (0032), Body-Varianten (0033), Jobs (0034), Handbuch-Technik (0035).

Änderungen nur durch einen **neuen ADR** mit „Ersetzt durch ADR-XXXX", freigegeben von den Maintainern.
Nicht eingefroren: visuelle Details (folgen `refactoring/ui/`), Tool-Inhalte, Migrationsreihenfolge
(Runde 7). Unverifiziert bleiben nur Plattformdetails (iOS-Flavors, Web-Jobs im Browser,
`deferred` in echter Größe, reines Dart-SDK im Workspace) – sie ändern die Architektur nicht.

## 11. Offene Technik (Stand Runde 6)

Alle Spikes S-1…S-10 sind ausgeführt und bestanden: Workspace/Compile (S-1/S-1b), Kern-Assets (S-2),
`deferred` (S-3), Generator (S-4/S-4b), Textkatalog (S-5), Ausgabe (S-6), async/Job-Stream (S-6b),
Web-Speicher (S-7), Flavors (S-8), Smoke (S-9), Jobs/Server (S-10). Offen und nur im Prototyp prüfbar:
iOS-Flavors, Web-Job-Laufzeit im Browser, ~1.000 echte `deferred`-Module, Dart-SDK-Auflösung im
Workspace. Siehe [`spikes/README.md`](spikes/README.md).

## 12. Nachtrag Runde 4.1 (Review)

Der unabhängige Review (`review/opus-5.5-2026-12-01.md`) hat zwei Blocker und mehrere Lücken gefunden.
Korrekturen: **ADR-0019** (reiner Dart-Textkatalog statt `gen-l10n` im Kern), **ADR-0020**
(`run()`/`ToolOutput`/`ToolCodec`), **ADR-0021** (Generator, `AssetSource`, `GcwObservable`, App-seitiges
`deferred`), **ADR-0022** (native Varianten). Die Statusangaben in [`anforderungen.md`](anforderungen.md) sind auf
„teilweise" korrigiert, wo die Umsetzung noch offen ist.

## 13. Nachtrag Runde 4.4 (Voll-Review)

Der vollständige Review ([`review/opus-5.5-full-2026-12-01.md`](review/opus-5.5-full-2026-12-01.md)) zählt 1.182 Einträge = **1.056 Tools**
+ 118 Selections + 8 App-Seiten. Korrekturen: **ADR-0024** (async `run`), **ADR-0034** (Job-Stream), **ADR-0025**
(Symboltabellen), **ADR-0026** (Einzeltool/Familie/Symboltabelle, Shared-Code, Metadaten), **ADR-0027**
(Lock/Constraints/Forks), **ADR-0028** (Runner), **ADR-0029** (Subroutes), **ADR-0030** (Server-Katalog),
**ADR-0032** (Mehrsprachigkeit) und **ADR-0033** (Body-Varianten, Q-11). Status: 9 adressiert / 16
teilweise.

## 14. Nachtrag Runde 5.1 (Spikes, Jobs, Spec-Merge)

Alle Spikes S-1 bis S-10 sind abgeschlossen. Ergebnisse:

| Spike | Befund | Folge |
|---|---|---|
| S-3 | `deferred` splittet nur im JS-Build; Wasm bündelt alles | JS ist Primärziel (BUILD-016) |
| S-4b | 1.056 Definitionen in 1,6 s, 0 Datenimporte | ADR-0021/0026 bestätigt |
| S-1b | 6,6-MB-Server aus `dart compile exe`, 1.056 Tools | ADR-0002/0010 bestätigt |
| S-6b | Async, Fortschritt, Abbruch, Timeout ohne Flutter | ADR-0024 bestätigt |
| S-7 | 20 Tabs + 1.000 Verlaufsschlüssel = 335 KiB, Quota ~4,7 MB | Quota ist ein technischer Fehler, kein eigenes Limit (STATE-040, ADR-0043) |
| S-8 | Drei Flavors, ID/Name/Icon je Variante | ADR-0022 bestätigt |
| S-9 | 122 ms je Tool-Smoke | PR eine Konfiguration, Nacht volle Matrix |
| S-10 | Job-Stream, Abbruch in 2–4 ms, Server-Jobs responsiv | **ADR-0034** |

Die UI/UX-Spezifikation ist als **Teil B** (`spec/ui/`) mit der Architektur zusammengeführt; die
UI-Quelle bleibt Detailkatalog (DELTA-023). Offen ist nur die iOS-Seite der Varianten (manuell).

## 15. Nachtrag Runde 6.1 (Erweiterungspunkte, ADR-0036)

Zusätzlich zu „ein Tool = ein Ordner“ gibt es **Erweiterungspunkte**: Sammlungen, deren Mitglieder
Daten sind und deren Oberfläche einmal generisch gebaut wird. Verbindlich in
[`spec/17-erweiterungen.md`](spec/17-erweiterungen.md) (EXT-001–036).

| Erweiterungspunkt | Eintrag | UI | Registrierung |
|---|---|---|---|
| Koordinatenformate | `CoordinateFormatInfo` in einer Beitragsdatei `contrib/coordinate_formats.dart` | `GcwCoordinateInput` liest die Liste | Provider-Funktion |
| Zahlenfolgen | `Choice` + `SequenceFunction` (`members_data.dart`/`members.dart`) | eine Familien-View | Familienliste |
| Multitool | `Choice` + `Decoder` (`members_data.dart`/`members.dart`) | eine Multitool-View | Konsistenztest |
| Einheiten, Konstanten, Alphabete | `UnitCategory`, `ConstantInfo`, `AlphabetInfo` in `contrib/` | `UnitFieldKind`/`AlphabetFieldKind` | generiert |
| Irrationale Zahlen, Symboltabellen, Prüfziffern | Vertrag + Daten | generisch | generiert |

Regel in einem Satz: **Ein neuer Eintrag berührt nur seine Eintragsdatei, Texte und Tests – nie UI,
Router, zentrale Listen oder `pubspec`.** Die UI darf nicht über Schlüssel `switch`en.

## 16. Nachtrag R4 (ADR-0042)

Feldmodell `FieldSpec` + sealed `FieldKind` mit zentraler Prüfung im Kern; Tool-Arten `CalcTool`/`CodecTool` (`JobTool` **ersetzt durch ADR-0044**);
Einheiten, Konstanten, Alphabete als Daten-Erweiterungspunkte (Szenarien 15–17); Rahmen mit vier Zielen (APP-1).
Regeln: [`spec/02-tool.md`](spec/02-tool.md), [`spec/17-erweiterungen.md`](spec/17-erweiterungen.md) (EXT-038–041), [`spec/05-ui.md`](spec/05-ui.md) (UI-023–026).

## 17. Änderungen R6 Schritt 3 (ADR-0044 bis ADR-0050) [R6-S3]

Hinweis: KI-unterstützter Entwurf, nicht reviewt · Status: Vorschlag · Datum: 2026-12-07 · Betrifft: U3, Q1, Q2, P2, P3, T1.

Kurz: ein `run`-Vertrag für jedes Tool ([ADR-0044](adr/ADR-0044-einheitlicher-lauf-vertrag.md)); Regelfall Ordner im Kern, V5 nur für Eigen-View ([ADR-0045](adr/ADR-0045-ordner-pro-tool-paketschnitt.md));
Ausgabe mit `copy`/`display` ([ADR-0046](adr/ADR-0046-ausgabe-anzeige-und-kopierwert.md)); `CustomBody.kind` und `SymbolTableBody` ([ADR-0047](adr/ADR-0047-body-varianten-komplexe-ein-ausgabe.md));
Navigationsstapel je Tab ([ADR-0048](adr/ADR-0048-navigation-von-tool-zu-tool.md)); Tabs als Bottom-Sheet ([ADR-0049](adr/ADR-0049-tabs-bottom-sheet-vorschau-neustart.md));
einheitlich `shared_preferences` ([ADR-0050](adr/ADR-0050-persistenz-einheitlich-shared-preferences.md)). Der Lauf gehört dem Tab; ein Tab-Wechsel bricht ihn nicht ab.

Einheitlicher Lauf (Quelle: ADR-0044, Regeln RUN-011–024, RUN-028):

```mermaid
flowchart TD
  IN["Eingabe geaendert"] --> MODE{"runMode der Sitzung"}
  MODE -->|auto| DEB["250 ms Entprellung"]
  MODE -->|manual| STALE["Ergebnis veraltet, Button"]
  STALE -->|Button| START
  DEB --> START["RunController startet run"]
  START --> QUICK{"fertig unter 500 ms"}
  QUICK -->|ja| DONE["Ergebnis anzeigen"]
  QUICK -->|nein| VIS["Fortschritt und Abbrechen sichtbar"]
  VIS -->|checkpoint| DONE
  VIS -->|Abbrechen oder Tab schliessen| CANC["abgebrochen"]
  DONE --> SW{"2 langsame Laeufe oder einer ab 2 s"}
  SW -->|ja| MAN["Sitzung wechselt auf manual"]
```

Navigationsstapel eines Tabs (Quelle: ADR-0048, Regeln NAV-023–030):

```mermaid
flowchart TD
  TAB["Tab"] --> F1["Frame 1: Bild-Viewer"]
  F1 -->|OpenToolAction| F2["Frame 2: EXIF-Tool"]
  F2 -->|Zurueck| F1
  F2 -->|In neuem Tab oeffnen| NT["Neuer Tab nur mit Kind"]
  F1 --> LINK["Link und Teilen tragen nur das oberste Tool"]
  TAB --> SAVE["Neustart: Record v2 mit frames"]
```