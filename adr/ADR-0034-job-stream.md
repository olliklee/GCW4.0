# ADR-0034: Lang laufende Tools als Job-Stream

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Ersetzt durch ADR-0044 (zuvor: Vorschlag)   Klasse: C   Datum: 2026-12-01
Betrifft: U3, Q2, P2, T4
Ersetzt teilweise: ADR-0024 (JobSink/CancellationToken)

## Entscheidung

Ein Tool hat **zwei mögliche Formen**:

```dart
// einfach: synchrone oder asynchrone Berechnung, kein Fortschritt
FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);

// lang laufend: ein Stream typisierter Ereignisse
Stream<JobEvent> runJob(M model, RunContext ctx);
```

Beide Formen bekommen denselben `RunContext` (Assets + `pause()`), damit auch ein kurzes Tool Assets
laden kann. `runJob` ist die **einzige** Stelle mit Fortschritt, Abbruch und Teilergebnissen. Der
Tool-Runner liefert nach außen immer denselben Typ (`Stream<JobEvent>`); bei `run` ist das genau ein
`JobDone`.

```dart
sealed class JobEvent {}
final class JobProgress extends JobEvent { final int done; final int? total; final String? phaseKey; }
final class JobPartial  extends JobEvent { final ToolOutput output; }   // optional, Teilergebnis
final class JobDone     extends JobEvent { final ToolOutput output; }
final class JobFailed   extends JobEvent { final AppException error; }

final class RunContext {
  final AssetSource assets;
  final Future<void> Function() pause;   // VM/Server: No-op; Web: zeitbasiertes Yield
}
```

- **Kein `CancellationToken`, kein `throwIfCancelled`, kein `checkpoint()`:** Abbruch ist
  `subscription.cancel()`; der Generator endet am nächsten `yield`. Das ist strukturell und nicht
  vergessbar.
- **Kein `JobSink`:** Fortschritt ist ein Ereignis im Stream, kein Objekt, das die Logik aufruft.
- **`done`/`total` statt `double fraction`:** Prozent ist eine Darstellung, keine Logik. `total == null`
  heißt unbestimmt (heute `PROGRESS_COUNT`), `phaseKey` ersetzt beliebige Zwischenmeldungen.
- **`RunContext` bleibt klein:** Assets + `pause()`. Keine Locale, keine UI, kein Isolate.
- **Isolation ist Host-Sache:** Die App startet `runJob` in einem Isolate und spiegelt die Ereignisse;
  der Server tut dasselbe. Der Kern weiß nichts davon.
- **Server:** Tools mit `longRunning: true` laufen über den Job-Endpunkt
  (`POST /tools/<id>/jobs` → 202, `GET /jobs/<id>` → Zustand/Fortschritt/Ergebnis,
  `DELETE /jobs/<id>` → Abbruch). Kurze Tools bleiben synchron mit Timeout.
- **UI:** **eine** `GcwJobArea` rendert inline einen `JobState` (idle/running/done/failed) aus dem
  Stream. Kein Tool baut einen eigenen Fortschrittsdialog, kein `Navigator.pop` im `build()`.

## Kontext

Der Bestand hat 23 Definitionen `…Async(GCWAsyncExecuterParameters` in 20 Dateien (breitere Suche: 29 Treffer,
inkl. Aufrufer),
dazu 25 × `DoubleText(PROGRESS, …)`, 3 × `IntegerText(PROGRESS_COUNT, …)`, 144 `sendAsyncPort`-Treffer
und globale Zähler (`_currentCombination`, `_nextSendStep`). `GCWAsyncExecuter` ist 224 Zeilen mit
`Isolate.spawn`, globalem `_isolate`, drei fast identischen Fortschrittsringen, festen Farben/Maßen
(`Colors.amber`, 230 × 150), `Navigator.pop` im `build()` und einem Sonderpfad (`webProgress`) für Web.

Das ist dreifach problematisch: **Logik** (globale Zähler, Rohbotschaften, `SendPort` in den
Parameterklassen), **UI** (ein Dialog-Widget mit Layout- und Lifecycle-Überraschungen) und **Server**
(Fortschritt/Jobs sind laut ADR-0024/BUILD-012 ausgeschlossen, obwohl einzelne Tools Minuten laufen).

Der Spike S-10 zeigt, dass ein Stream aus typisierten Ereignissen alle drei Punkte mit **einem**
Vertrag löst: Abbruch in 2–4 ms, Server während des Jobs responsiv (3 ms), Zustandsmaschine eindeutig.

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Bestand (`GCWAsyncExecuter`, `SendPort`, `DoubleText`) | U3, Q2 teils | globale Zähler, drei Ringe, Web-Sonderpfad | keine | – | Isolate nativ, Web blockiert ohne Chunking |
| 2. **Stream `JobEvent` + `RunContext.pause`** | U3, Q2, P2 | ein Vertrag, struktureller Abbruch | keine | 23 Jobs umstellen | Isolate nativ, Web chunked |
| 3. `JobSink` + `CancellationToken` (ADR-0024) | U3, Q2, P2 | zwei Objekte, Abbruch vergessbar | keine | 23 Jobs umstellen | wie 2 |

## Begründung

Option 2 ist die kleinste Form, die alle drei Ziele erfüllt: Ein Tool, das lange rechnet, ist eine
Funktion, die Ereignisse liefert. Damit fallen drei Konzepte weg (`JobSink`, `CancellationToken`,
`checkpoint`), und der Server kann denselben Stream in einen Job-Datensatz schreiben, ohne die Logik zu
kennen. Option 3 funktioniert, verlangt aber in jeder Schleife ein `throwIfCancelled()` und ein
`await checkpoint()` – genau die Fehlerquelle, die den Bestand unübersichtlich macht.

## Konsequenzen und Risiken

- **Hot Loops:** Ein `yield` je 1.000 Schritte kostet wenig (S-10: 45 Mio. Schritte/s inkl. Ereignissen);
  feiner als ~100 Schritte je Ereignis ist unnötig und teuer.
- **Isolate:** `Isolate.kill` ist hart; `finally` im Isolate läuft nicht. Der Host muss den Zustand
  selbst auf `cancelled` setzen (S-10).
- **Web:** kein Isolate; `pause()` yieldet zeitbasiert (≥ 8 ms). Das Verhalten ist in S-10 **nicht gemessen** und wird im Prototyp im Browser geprüft (F8).
- **Server:** Job-Registry im RAM, TTL (Standard 10 min), keine Persistenz; `DELETE` auf einem fertigen
  Job ist **409**, nicht „cancelled“ (S-10-Befund). Job-IDs sind zufällig, nicht fortlaufend (der Spike
  nutzte laufende Nummern). Nebenläufigkeit wird begrenzt (Standard 2 Jobs).
- **UI:** `GcwJobArea` ist zustandslos gegenüber dem Tool; sie abonniert den Stream und zeigt `done/total`.
  Ein Tab-Wechsel kündigt das Abonnement (NAV-011), kein Sonderweg.
- **Migration:** 23 Jobs werden umgestellt; `GCWAsyncExecuter`, `PROGRESS`/`PROGRESS_COUNT`,
  `webProgress` und die globalen Zähler entfallen.
- **Risiko:** Ein Tool, das keine sinnvollen `total` kennt, zeigt unbestimmt; das ist gewollt.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: `runJob` ist additiv, `run` bleibt für einfache Tools. Überprüfen, wenn ein Job mehr als
~1 Mio. Ereignisse liefert, wenn Web-Chunking die Laufzeit spürbar verlängert oder wenn der Server
persistente Jobs (Neustart, mehrere Instanzen) braucht.

## Annahmen

A-22 (Job-Registry im RAM genügt für die Server-Variante), Q-08 (Prototyp zeigt einen Job), NAV-011
(Abbruch beim Tab-Wechsel). Review B1, S-10.
