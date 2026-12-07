# 19 · Lauf-Vertrag (ein `run` für jedes Tool)

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Entwurf (R6 Schritt 3) · Datum: 2026-12-07 · Betrifft: Q1, Q2, U3, P2, P4, T5 · ADR-0044

Jedes Tool hat **einen** Lauf-Vertrag. Es gibt keine Tool-Art „lang laufend“. Ein zentraler `RunController` je Tab-Sitzung führt jeden Lauf aus. Die Regeln `JOB-001…016`, `JOB-021…023` sind ENTFALLEN
([`15-jobs.md`](15-jobs.md)); der Server-Teil (Jobs `202/GET/DELETE`) bleibt dort (JOB-017 ENTFALLEN, JOB-018/019/020/024–026 gelten weiter).
„Prüfweg“-Tests mit `_test.dart` sind Zieltests, außer der Prototyp enthält sie heute (siehe README, Prüfweg lesen); Grundlage ist [Spike S-12](../spikes/s12-run-contract/README.md) (9 Tests, VM und Edge).

## 1. Vertrag und Ereignisse

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-001 | Jedes Tool MUSS genau einen Lauf-Vertrag haben: `run(M model, RunContext ctx)` (`CalcTool`) bzw. `encode`/`decode` (`CodecTool`); Rückgabe `FutureOr<Result<ToolOutput>>` **oder** `Stream<RunEvent>`. Beide Tool-Arten erhalten dieselbe `RunContext` und denselben Rückgabevertrag. | U3, Q2, ADR-0044 | Compiler (sealed `Tool`), `tool_contract_test.dart` |
| RUN-002 | „Lang laufend“ DARF weder Tool-Art noch Definitionsfeld sein. `JobTool`, `ToolDefinition.longRunning`, `runJob`, `JobEvent`, `JobController` und `GcwJobArea` DÜRFEN im Neubau NICHT vorkommen. | T5, ADR-0044 | `forbidden_api_test.dart` |
| RUN-003 | `RunEvent` MUSS `sealed` sein mit genau `RunProgress`, `RunPartial`, `RunDone`, `RunError`; weitere Varianten brauchen einen ADR. | Q2, ADR-0044 | `run_event_test.dart` |
| RUN-004 | `RunProgress` MUSS `done` (int) und `total` (int?) führen; `total == null` bedeutet unbestimmt. Ein Prozentwert (`double`) ist unzulässig. | U3, ADR-0044 | `run_event_test.dart` |
| RUN-005 | Ein Stream-Lauf MUSS mit genau einem `RunDone` **oder** `RunError` enden; danach DÜRFEN keine Ereignisse folgen. Ein Rückgabewert ohne Stream ist ein einziges `RunDone`/`RunError`. | Q1, ADR-0044 | `run_stream_test.dart` |
| RUN-006 | `RunContext` DARF nur `assets`, `catalogs`, `isCancelled`, `progress(done, total)`, `progressIndeterminate([done])`, `partial(output)` (RUN-031) und `checkpoint()` enthalten; Locale, UI, Isolate, Zeit und Zufall sind unzulässig. | P2, ADR-0044 | `imports_test.dart`, Review |
| RUN-007 | `await ctx.checkpoint()` MUSS zeitbasiert yielden (ca. alle 8 ms Arbeit, auf VM, Web und Server gleich) und nach `cancel()` `RunCancelled` werfen; ein `CancellationToken` oder `throwIfCancelled()` ist unzulässig. | U3, P4, ADR-0044, S-12 | `run_checkpoint_test.dart`, `run_web_test.dart` |
| RUN-008 | Ein Tool, dessen Lauf länger als etwa 100 ms dauern kann, SOLL in seiner äußeren Schleife `await ctx.checkpoint()` rufen und Fortschritt melden. Der Wechsel schnell ↔ langsam DARF weder Signatur noch Definition ändern. | U3, ADR-0044 | Review (CHK-043) |
| RUN-009 | Synchroner Code ist nicht unterbrechbar (gemessen: 2048 ms Timer-Versatz bei 2-s-Block). Ein Tool, das ≥ 500 ms synchron blockieren kann, MUSS `async` mit `checkpoint()` sein; der Rahmen DARF für Sync-Blockaden weder Fortschritt noch Abbrechen zusagen. | Q2, S-12 | Review (CHK-043) |
| RUN-010 | Ein Isolate-Adapter (nur VM/Server) KANN als optionale Hülle existieren; er DARF NICHT Teil des Vertrags sein. Harter Abbruch MUSS `Isolate.spawn` + `kill` nutzen, nicht `Isolate.run`. | P2, S-12 | Review, `imports_test.dart` |

## 2. RunController und Sitzung

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-011 | `RunController` und `ToolSession` MÜSSEN im Kern liegen (kein Flutter-Import) und je Tab-Sitzung (und Frame, NAV-024) genau eine Instanz haben; das Widget DARF den Lauf NICHT besitzen. | P2, U3, ADR-0044 | `imports_test.dart`, `run_session_test.dart` |
| RUN-012 | Der `RunController` MUSS die Zustände `idle`, `running`, `runningVisible`, `done`, `error`, `cancelled` führen; `stale` MUSS die `ToolSession` führen (Modus `manual`, Eingabe seit dem Lauf geändert). | Q2, ADR-0044 | `run_controller_test.dart` |
| RUN-013 | Der Zustand `runningVisible` MUSS erst nach 500 ms Laufzeit eintreten; ein früher beendeter Lauf DARF keinen sichtbaren Zwischenzustand erzeugen. | U3, ADR-0044, S-12 | `run_controller_test.dart` |
| RUN-014 | Ein neuer Start MUSS einen laufenden Lauf derselben Sitzung abbrechen; nur der **neueste** Lauf DARF Zustand und Ergebnis schreiben. | U3, ADR-0044 | `run_controller_test.dart` |
| RUN-015 | Abbruch MUSS Zustand `cancelled` ergeben und DARF NICHT als Fehler gemeldet werden (ERR-018); die Eingaben bleiben. | Q1, ADR-0044 | `run_controller_test.dart` |
| RUN-016 | Ein Tab-Wechsel DARF einen Lauf NICHT abbrechen. Das Widget hört nur zu (`states`) und liest beim Anhängen `controller.state`; das Ergebnis MUSS beim erneuten Anzeigen da sein. | U3, ADR-0044 | `run_session_test.dart` („Lauf geht weiter ohne Zuhörer“) |
| RUN-017 | Das Schließen eines Tabs MUSS alle Läufe seiner Sitzung abbrechen und die Sitzung entsorgen; das Öffnen eines Kindtools (NAV-024) DARF den Lauf des Eltern-Frames NICHT abbrechen. | U3, ADR-0044/0048 | `tabs_test.dart` |
| RUN-018 | Ein unerwarteter Fehler im Lauf MUSS als `RunError(InternalException)` den Zustand `error` setzen und im `ErrorCenter` landen (`handled: true`). | Q1, ADR-0044 | `run_error_test.dart` |
| RUN-019 | Ein Lauf MUSS nach 30 s mit `RunError(AppException.limit(kind: time))` enden, sofern `ToolDefinition.timeLimit` nichts anderes setzt. Das Limit wirkt nur an `checkpoint()` (Rechengrenze, Q-27). | U3, ADR-0044 | `run_timeout_test.dart` |

## 3. Betriebsart `runMode`

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-020 | Die Definition MUSS `runMode: RunMode` (`auto` \| `manual`, Standard `auto`) führen; `manual` ist ein Hinweis auf ein bekanntes langsames Tool, keine Tool-Art. | T5, ADR-0044 | Review, `tool_session_test.dart` |
| RUN-021 | Unter `auto` MUSS der Rahmen live mit 250 ms Entprellung rechnen, jede neue Eingabe MUSS den laufenden Lauf abbrechen, und es DARF keinen Run-Button geben. | U3, ADR-0044 | `tool_session_test.dart` |
| RUN-022 | Unter `manual` MUSS der Rahmen von Anfang an einen Run-Button zeigen; eine Eingabeänderung MUSS das Ergebnis als `stale` markieren und DARF NICHT rechnen. | U3, ADR-0044 | `tool_session_test.dart` |
| RUN-023 | Die reine Funktion `shouldSwitchToManual(List<Duration> lastDurations, {threshold, hardLimit, slowRuns})` MUSS im Kern liegen: `true`, wenn die letzten `slowRuns` (2) beendeten Läufe in Folge ≥ `threshold` (500 ms) waren **oder** ein Lauf ≥ `hardLimit` (2 s). Die Werte sind Startwerte, nicht kalibriert (A-27). | U3, ADR-0044 | `should_switch_test.dart` |
| RUN-024 | Unter `auto` MUSS `shouldSwitchToManual == true` die **Sitzung** auf `manual` umschalten (nicht die Definition, nicht dauerhaft); der Rahmen MUSS den Wechsel anzeigen. Ein Zurückschalten auf live innerhalb der Sitzung ist NICHT vorgesehen (Q-33). | U3, ADR-0044 | `tool_session_test.dart`, Review |

## 4. Darstellung (zentrale `GcwRunArea`)

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-025 | Die UI MUSS **eine** `GcwRunArea` **inline im Ergebnisbereich** verwenden (kein modaler Dialog, kein `Navigator.pop`); tool-eigene Fortschrittsanzeigen sind unzulässig. | U1, Q2, UI ERR-87 | Review, `run_area_test.dart` |
| RUN-026 | Die `GcwRunArea` MUSS je Zustand darstellen: `idle` nichts (bei `manual` Button „Berechnen“); `running` nichts Neues (altes Ergebnis bleibt); `runningVisible` Fortschrittsleiste + „Abbrechen“ (Teilergebnis, falls geliefert); `done` das Ergebnis (OUT); `error` den Fehler (ERR); `cancelled` wie `idle`; `stale` altes Ergebnis abgedimmt mit „veraltet“ und Button. | U1, ADR-0044 | `run_area_test.dart` |
| RUN-027 | Fortschritt MUSS als `LinearProgressIndicator` gezeigt werden: `value = done/total` bei `total != null`, sonst `value: null` (unbestimmt). „Abbrechen“ MUSS auch ohne Fortschrittsdaten funktionieren. | U3, ADR-0044 | `golden_test.dart` (`runningVisible`, mit/ohne `total`) |

## 5. Server

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-028 | `POST /tools/<id>` MUSS bei Ende des Laufs innerhalb von `GCW_RUN_SYNC_MS` (Standard 500, A-28) mit `200` und dem Ergebnis antworten; läuft er länger, MUSS er als Job weiterlaufen und `202` mit `id` und `statusUrl` liefern. Der Tool-Autor DARF dafür nichts deklarieren. | P2, ADR-0044 | `api_run_test.dart` |
| RUN-029 | `GET /jobs/<id>` MUSS Zustand, `done`, `total`, das letzte `RunPartial` (als `partial`, getrennt von `output`, RUN-033) und bei Abschluss das Ergebnis liefern; `DELETE /jobs/<id>` MUSS einen laufenden Job abbrechen (JOB-018, JOB-025). Ein Endpunkt `POST /tools/<id>/jobs` DARF NICHT existieren. | P2, ADR-0044 | `api_run_test.dart` |
| RUN-030 | Synchroner Code blockiert den Server-Event-Loop; ein `202` ist nur für `async`/`checkpoint()`-Tools möglich. Der Server DARF eine Unterbrechbarkeit für Sync-Blockaden NICHT zusagen. **Gilt nur noch bei `GCW_ISOLATE` aus; mit Isolate (Standard) gilt RUN-034/035 (ADR-0053).** | P2, S-12 | Review |

## 6. Teilergebnisse (ADR-0052) [R6-S6b-B]
| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-031 | Ein Tool KANN ein Zwischenergebnis über `ctx.partial(ToolOutput)` melden (Standardweg, wie `ctx.progress`); der Rahmen MUSS daraus `RunPartial` machen, und nur das **letzte** Teilergebnis zählt. Der Rückgabestrom von `ToolEntry.runValues` DARF kein `RunPartial` enthalten (A-29). Ein Teilergebnis nach dem Ende des Laufs (`RunDone`/`RunError`/Abbruch) MUSS ignoriert werden. | Q2, P2, A-29, ADR-0052 | `run_partial_test.dart` |
| RUN-032 | `RunState.partial` MUSS nur in `running`/`runningVisible` gesetzt sein; `done`, `error` (auch Zeitlimit) und `cancelled` MÜSSEN es **verwerfen**. Die `GcwRunArea` MUSS es erst ab `runningVisible` zeigen (RUN-026), durch das Endergebnis ersetzen und nach „Abbrechen“ durch den Nutzer entfernen (`cancelled` wie `idle`). Bei Abbruch durch neue Eingabe (live) bleibt das **alte Endergebnis** stehen, nie das Teilergebnis. | U3, ADR-0052, A-47 | `run_partial_test.dart`, `run_area_test.dart` („Teilergebnis: sichtbar, Ende ersetzt es, Abbruch verwirft es“) |
| RUN-033 | `GET /jobs/<id>` MUSS das letzte Teilergebnis als **`partial`** (`ToolOutput`-JSON) liefern, getrennt von `output`; `output` DARF nur bei `state: done` stehen. Das `partial` MUSS nach Abbruch, Fehler und Ende abrufbar bleiben (der Client kennt den Zustand). Auch die `202`-Antwort MUSS `partial` enthalten, sofern eines vorliegt. Das OpenAPI-Schema des Jobs MUSS `partial`, `output` und `problem` beschreiben. | P2, ADR-0052, RUN-029 | `files_api_test.dart` („Teilergebnisse im Job“) |

## 7. Server-Isolate (ADR-0053) [R6-S6b-C]
| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| RUN-034 | Der Server MUSS jeden Tool-Lauf in einem **eigenen Isolate** ausführen (`dart:isolate`), solange `GCW_ISOLATE` (BUILD-031) nicht aus ist. Es gibt genau diese eine Regel, keine Ausnahme je Tool (kein Schalter in `ToolDefinition`). Der Tool-Code MUSS unverändert bleiben: gleicher `RunContext`, gleiche `RunEvent`s. | P2, ADR-0053, S-12 | `isolate_test.dart` („Isolate-Lauf liefert …“) |
| RUN-035 | Das Zeitlimit (RUN-019) und `DELETE /jobs/<id>` MÜSSEN den Isolate mit `kill(priority: Isolate.immediate)` beenden, **auch wenn das Tool synchron und ohne `checkpoint()` rechnet**. Der Job-Zustand (`failed` + `limit`/`time`, `cancelled`) und die HTTP-Antworten (504, 200/409) MÜSSEN wie bisher sein; der Server MUSS währenddessen anderen Anfragen antworten. Ein Isolate, der ohne Endereignis endet oder unbehandelt fehlschlägt, MUSS zu `error_internal` werden (ERR-013). | P2, Q1, ADR-0053, RUN-019 | `isolate_test.dart` („Zeitlimit beendet …“, „DELETE … beendet den Isolate“, „Registry … (exited)“, „kill beendet eine Endlosschleife“) |
| RUN-036 | Über die Isolate-Grenze DÜRFEN nur sendbare Daten gehen: hin Tool-ID, Eingabewerte (JSON-Werte, `Uint8List`) und Asset-Wurzel; zurück `RunProgress`, `RunPartial`, genau ein `RunDone` oder `RunError` (ohne `cause`/`stack`). Die Tool-Liste MUSS im Isolate über eine Top-Level-Funktion (`CatalogLoader`) neu aufgebaut werden; `ToolEntry` und Closures DÜRFEN NICHT gesendet werden. Teilergebnisse und Fortschritt MÜSSEN weiter beim Job-Abruf ankommen (RUN-029/033). | RUN-029, RUN-033, ADR-0053 | `isolate_test.dart`, `files_api_test.dart` |
| RUN-037 | `gcw_core` DARF NICHT von Isolates abhängen (ARCH-017); `dart:isolate` ist nur im Server erlaubt (ARCH-019). Im Web und bei `GCW_ISOLATE` aus bleibt der Abbruch **kooperativ** (RUN-009): Dort DARF keine Unterbrechbarkeit synchroner Tools zugesagt werden, und `checkpoint()` bleibt Pflicht für Tools, die ≥ 500 ms blockieren können. | RUN-009, ARCH-017, ARCH-019, ADR-0053 | `architecture_rules_test.dart` (ARCH-017/019), Review (CHK-043) |
