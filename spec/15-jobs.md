# 15 · Server-Jobs (Lauf-Vertrag: 19-lauf.md)

Status: Vorschlag (R6, Schritt 8c) · Datum: 2026-12-07 · Betrifft: U3, Q2, P2

**R6 (ADR-0044, ADR-0053):** Der Lauf-Vertrag für App und Server steht in [`19-lauf.md`](19-lauf.md) (RUN-001–037). Diese Datei behält nur die Server-Job-Registry (JOB-018–020, 024–026). Die übrigen JOB-Regeln sind ENTFALLEN und je Zeile auf die Nachfolgeregel verwiesen; die alten Namen stehen nur noch dort als Historie. Ein Server-Job entsteht, wenn ein Lauf die Wartezeit `GCW_RUN_SYNC_MS` überschreitet (RUN-028); jeder Lauf läuft im eigenen Isolate (RUN-034).

| ID | Regel | Rückverweis | Prüfweg |
|---|---|---|---|
| JOB-001 | ENTFALLEN (siehe ADR-0044, RUN-001): zwei Tool-Formen `run`/`runJob`; es gibt einen Lauf-Vertrag. | U3, ADR-0044 | – |
| JOB-002 | ENTFALLEN (siehe RUN-001, RUN-005): Rückgabe ist `FutureOr<Result<ToolOutput>>` oder `Stream<RunEvent>`. | U3, ADR-0044 | – |
| JOB-003 | ENTFALLEN (siehe RUN-003): `RunEvent` statt `JobEvent`. | Q2, ADR-0044 | – |
| JOB-004 | ENTFALLEN (siehe RUN-004): `RunProgress(done, total?)`. | U3, ADR-0044 | – |
| JOB-005 | ENTFALLEN (siehe RUN-007, RUN-008): Fortschritt kommt über `checkpoint()`/`progress()`, nicht über eine feste Schrittzahl. | Q2, ADR-0044 | – |
| JOB-006 | ENTFALLEN (siehe RUN-005): genau ein `RunDone` oder `RunError`. | Q1, ADR-0044 | – |
| JOB-007 | ENTFALLEN (siehe RUN-006): `RunContext` mit `checkpoint()`/`progress`. | P2, ADR-0044 | – |
| JOB-008 | ENTFALLEN (siehe RUN-007): kooperativer Abbruch über `checkpoint()`; `StreamSubscription.cancel()` allein genügt nicht (Sync-Code, Web). | U3, ADR-0044 | – |
| JOB-009 | ENTFALLEN (siehe RUN-014, RUN-015): Abbruch und „nur neuester Lauf schreibt“. | U3, ADR-0044 | – |
| JOB-010 | ENTFALLEN (siehe RUN-007): `pause()` ersetzt durch `checkpoint()`. | P4, ADR-0044 | – |
| JOB-011 | ENTFALLEN (siehe RUN-010): Isolate nur als optionaler VM-Adapter, nicht Pflicht (Web hat keine Isolates). | U3, ADR-0044 | – |
| JOB-012 | ENTFALLEN (siehe RUN-025): `GcwRunArea` statt `GcwJobArea` (inline, kein Dialog bleibt). | U1, ADR-0044 | – |
| JOB-013 | ENTFALLEN (siehe RUN-026, RUN-027): Zustände und Fortschrittsleiste. | U3, ADR-0044 | – |
| JOB-014 | ENTFALLEN (siehe RUN-014, RUN-021): neue Eingabe bricht ab, nur der neueste Lauf schreibt. | U3, ADR-0044 | – |
| JOB-015 | ENTFALLEN (siehe RUN-016, RUN-017): Ein Tab-Wechsel bricht den Lauf **nicht** ab; Tab schließen bricht ab. | U3, ADR-0044 | – |
| JOB-016 | ENTFALLEN (siehe RUN-028): kein `longRunning`; der Server wandelt einen Lauf nach `GCW_RUN_SYNC_MS` in einen Job. | P2, ADR-0044 | – |
| JOB-017 | ENTFALLEN (siehe RUN-028, RUN-029): `POST /tools/<id>` liefert `200` oder `202` mit `id` und `statusUrl`; `GET /jobs/<id>` bleibt. | P2, ADR-0044 | – |
| JOB-018 | `DELETE /jobs/<id>` MUSS einen laufenden Job abbrechen (`cancelled`); auf einem beendeten Job MUSS `409` kommen, der Zustand bleibt. | P2, S-10 | `api_test.dart` |
| JOB-019 | Die Job-Registry MUSS begrenzt sein (Standard: 2 gleichzeitige Jobs, Aufbewahrung 10 min, RAM); Job-IDs MÜSSEN zufällig sein, nicht fortlaufend. | P2, A-22 | `job_limit_test.dart` |
| JOB-020 | Die Bestandsnamen `GCWAsyncExecuter`, `JobSink`, `CancellationToken`, `PROGRESS`/`PROGRESS_COUNT` und `webProgress` DÜRFEN im Neubau nicht vorkommen. | T4, ADR-0034 | `forbidden_api_test.dart` |
| JOB-021 | ENTFALLEN (siehe RUN-019): Zeitlimit als `RunError`. | U3, ADR-0044 | – |
| JOB-022 | ENTFALLEN (siehe RUN-001, RUN-006): Der Kern baut das Modell aus geprüften Werten; Assets liefert der Host über `RunContext`. | P2, ADR-0044 | – |
| JOB-023 | ENTFALLEN (siehe RUN-018): unerwarteter Fehler → `RunError(InternalException)`. | Q1, ADR-0044 | – |
| JOB-024 | Ein dritter gleichzeitiger Job MUSS `429` mit `Retry-After` liefern (keine Warteschlange); die maximale Server-Laufzeit ist das Kleinere von `ToolEntry.timeLimit` und `GCW_JOB_TIMEOUT_MS` (RUN-019, RUN-035). | P2, A-22 | `job_limit_test.dart` |
| JOB-025 | Ein abgelaufener oder unbekannter Job MUSS `404` liefern; `failed` wird als `{"state":"failed","problem":{…}}` (problem+json) ausgegeben. | P2 | `api_test.dart` |
| JOB-026 | Server-Jobs MÜSSEN über `GCW_JOB_MAX`, `GCW_JOB_TTL_MS` und `GCW_JOB_TIMEOUT_MS` konfigurierbar sein (Defaults 2, 600000, 600000). | P2, ADR-0034 | `config_test.dart` |
