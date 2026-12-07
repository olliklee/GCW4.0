# Spikes – Plan und Ergebnisse (Runde 4.2)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: S-1 bis S-10 ausgeführt · Datum: 2026-12-01 · Betrifft: P1, P2, P3, P4, T1, T2, U1, Q2

Je Spike wird beim Ausführen ein eigener Ordner `spikes/<name>/` mit `README.md` (Frage, Code,
Ergebnis in höchstens 5 Zeilen, Entscheidung) angelegt. Der Code ist Wegwerfcode und wurde nach der
Auswertung entfernt; es bleiben nur die Ergebnis-READMEs.

## Ergebnisse (2026-12-01)

| Nr. | Ergebnis | Konsequenz |
|---|---|---|
| S-1 | **bestanden mit Einschränkung:** Workspace baut, Server kompiliert (`dart compile exe`) und läuft (`server-ok`). Kein eigenständiges Dart-SDK installiert, daher „ohne Flutter-SDK“ nicht voll bewiesen. | ADR-0002/0010 tragen; S-1b (Server-Build mit reinem Dart-SDK) offen. |
| S-2 | **bestanden:** Kern-Asset in `flutter test`, `flutter build bundle` und `flutter build web` vorhanden (`packages/gcw_core/...`). | ADR-0003/0021 bestätigt; `AssetSource` bleibt. |
| S-4 | **bestanden:** 1.200 Ordner in **3,1 s**, `--check` identisch; Bootstrap ohne Analyzer/Mirrors. | ADR-0021 bestätigt; Laufzeit < 30 s. |
| S-5 | **bestanden:** ARB→Dart-Katalog, Platzhalter, Fallback, Plural (`text-catalog-ok`). | ADR-0019 bestätigt; kein `gen-l10n` im Kern. |
| S-6 | **bestanden:** Schema, `Result`, `ToolOutput`, JSON-Roundtrip (`output-contract-ok`). | ADR-0020 bestätigt. |
| S-3 | **bestanden mit Befund:** JS baut 10 Teildateien (`main.dart.js_1…10.part.js`), Wasm bündelt alles in `main.dart.wasm`. | JS ist Primärziel; BUILD-016/ADR-0005 angepasst. |
| S-4b | **bestanden:** 1.056 Definitionen in **1,6 s** gescannt/gebootstrappt, `--check` identisch, 0 Datenimporte in Definitionen. | ADR-0021/0026 bestätigt. |
| S-1b | **bestanden:** `dart compile exe` in 5,1 s → 6,6-MB-Server, `/tools` mit 1.056 Einträgen, 404 als JSON. | ADR-0002/0010 bestätigt. |
| S-6b | **bestanden:** `Future`-`run`, Fortschritt, Abbruch, Timeout in reinem Dart (`async-job-ok`). | ADR-0024 bestätigt. |
| S-7 | **bestanden:** 20 Tabs + 1.000 Verlaufsschlüssel = 335 KiB, Schreiben 14 ms, Quota ~4,7 MB. | ADR-0004 bestätigt; Verlauf gedeckelt (STATE-010). |
| S-9 | **bestanden:** 122,5 ms je Tool, 50 Tools in 6,1 s. | ADR-0009 bestätigt: PR eine Konfiguration, Nacht volle Matrix. |
| S-8 | **bestanden:** drei Flavors bauen; App-ID und Label je Variante, Icon per Ressource je Dichte. | ADR-0022 bestätigt; Icon in allen Dichten ersetzen. |
| S-10 | **bestanden:** Job-Stream, Abbruch in 2–4 ms, Server-Job 202/GET/DELETE, `/health` in 3 ms. | ADR-0034; ersetzt `JobSink`/Token aus ADR-0024. |
| S-11 | **bestanden mit Einschränkung (Review R6):** Ein Ordner pro Tool geht nur als Workspace mit zwei Paketen je Tool (logic rein Dart, ui Flutter); lose Dateien außerhalb von Paketen scheitern. Kosten: zwei pubspec je Tool, pub get/IDE bei ~800 Tools nicht gemessen. Details: [s11-tool-folder/README.md](s11-tool-folder/README.md). | Grundlage für ADR zu Punkt 8. |
| S-12 | **bestanden (Review R6):** ein Lauf-Vertrag für alle Tools (FutureOr/Stream), 500-ms-Schwelle, unbestimmter Fortschritt, Lauf gehört dem Tab; Isolate.run 0,28 ms leer; Sync-Code ist nirgends unterbrechbar (Web: kein Isolate). Details: [s12-run-contract/README.md](s12-run-contract/README.md). | JobTool entfällt; Grundlage für ADR zu Punkt 3/10/17. |
| S-13 | **bestanden (Review R6):** localStorage-Grenze bei ~5.081 Sätzen à 1 KiB (QuotaExceededError); IndexedDB via package:web ~10,7 GB Quota; HistoryStore.add darf nicht alles neu laden. Details: [s13-persistence/README.md](s13-persistence/README.md). | Grundlage für ADR zu Persistenz (Punkt 22), RecordStore. |

## Offene Spikes

Keine. Offen bleibt nur die iOS-Seite der Varianten (manuell, ADR-0023).
