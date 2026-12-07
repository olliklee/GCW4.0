# ADR-0024: Asynchrone Ausführung, Jobs und Abbruch

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Ersetzt durch ADR-0044 (zuvor: Vorschlag)    Klasse: C   Datum: 2026-12-01
Betrifft: Q2, U3, P2, P4
Ersetzt teilweise: ADR-0020

## Entscheidung

Die Ausführung wird asynchron-fähig:

```dart
FutureOr<Result<ToolOutput>> run(M model, RunContext ctx);

final class RunContext {
  final AssetSource assets;
  final JobSink sink;          // Fortschritt/Checkpoint (UI ERR-77–88)
  final CancellationToken cancel;
  final Duration? deadline;
}
```

`ToolJobController` und `JobSink` werden aus der UI-Spezifikation übernommen; der Kern nutzt
`GcwObservable`, die App adaptiert an Flutter. Der Server bildet Abbruch/Zeitlimit auf 504 ab; Web
läuft ohne Isolate (Kooperativ, Chunking). Synchrone Tools dürfen weiterhin direkt `Ok(...)` liefern.

## Detailvertrag

```dart
final class RunContext {
  final AssetSource assets;
  final JobSink sink;
  final CancellationToken cancel;
  final Duration? timeout;
}

abstract interface class JobSink {
  void progress(double? fraction, {String? labelKey});
  Future<void> checkpoint();          // yield/abbrechen prüfen
}

abstract interface class CancellationToken {
  bool get isCancelled;
  void throwIfCancelled();
}

abstract interface class AssetSource {
  Future<Uint8List> load(String path);
  Future<String> loadString(String path);
}
```

- `NoopJobSink`/`NoopCancellation` sind Defaults für sync-Tools.
- **Keine Locale im RunContext:** Logik und `run.dart` kennen keine UI-Sprache. Sprachabhängige
  Werkzeuge (z. B. Zahlwörter) führen die Sprache als **Eingabefeld**, nicht als Kontext. Fehlertexte
  werden außerhalb der Logik (UI/Server) lokalisiert.
- `checkpoint()` ist der einzige Punkt, an dem ein langer Lauf unterbrochen wird; auf Web gibt es
  kein Isolate, also muss die Logik in Chunks arbeiten.
- Fortschritt ist optional (`fraction == null` = unbestimmt); der Rahmen zeigt ihn nur, wenn vorhanden.
- Der Server nutzt einen No-op-Sink, eine Deadline und keine Fortschrittsausgabe; `Cancelled`/
  `Timeout` → 504.
- `ToolJobController` lebt in der App, hält den Token und drosselt Fortschritt; der Kern kennt ihn nicht.

## Kontext

Der bisherige Vertrag `Result<ToolOutput> run(M model)` ist synchron. Im Bestand laufen **233
Registry-Einträge** über `GCWAsyncExecuter` (185 Zahlenfolgen, 24 Prüfziffern, 7 Basen …), 44
Logikdateien nutzen `Future`, 26 `SendPort`/`GCWAsyncExecuterParameters`. Assets sind nur asynchron
ladbar; NAV-011 verlangt Job-Abbruch beim Tab-Wechsel. Die UI-Spec hat das Job-Modell bereits
(ERR-77–88), der Arc-Entwurf nicht (Review B1).

## Optionen

| Option | Deckt IDs ab | Wartbarkeit | Abhängigkeiten | Migration | Web/Performance |
|---|---|---|---|---|---|
| 1. Synchron (bisher) | B1 nein | einfach, aber falsch | – | – | blockiert UI |
| 2. **`FutureOr` + RunContext/JobSink** | Q2, U3, P2, P4 | ein Vertrag für sync/async | keine | Tools anpassen | Chunking, kein Isolate |
| 3. Zwei APIs (sync/async) | teils | zwei Pfade | – | hoch | – |

## Begründung

`FutureOr` lässt einfache Tools unverändert und erlaubt langen Tools Fortschritt/Abbruch. Ein
`RunContext` bündelt Assets, JobSink, Abbruch und Deadline – dieselbe Struktur für App, Server und
Tests. Zwei APIs (Option 3) würden den Harnisch und den Server verdoppeln.

## Konsequenzen und Risiken

- **Assets** werden über `ctx.assets` geladen; kein `rootBundle`/`dart:io` im Kern.
- **UI** zeigt Fortschritt und „Abbrechen“; Tab-Wechsel bricht den Job ab (NAV-011).
- **Server** ist synchron mit Timeout; `CancelledException`/`LimitExceeded` → 504.
- **Web** hat keine Isolates; lange Berechnungen müssen in Chunks mit `await`/Checkpoint laufen.
- **Tests** brauchen einen Fake-`JobSink` und einen synchronen `pump`-Pfad.
- **Spike S-6b:** async `run` + Asset + Abbruch in VM, Web und Server.

## Umkehrbarkeit / Überprüfen, wenn

Mittel: `FutureOr` ist additiv; ein Rückbau auf sync wäre für einfache Tools möglich, für lange nicht.
Überprüfen, wenn Web-Chunking die Laufzeit unbrauchbar macht oder der Server Jobs braucht.

## Annahmen

UI ERR-77–88 (Job-Modell), S-6b, Q-08 (Prototyp zeigt einen Job über `slow_counter`). Review B1.

## Nachtrag Runde 5.1 (ADR-0034)

Der **Job-Teil** dieses ADR ist ersetzt: Lange Tools liefern `Stream<JobEvent>` statt `Future` mit
`JobSink` und `CancellationToken`; Abbruch ist `subscription.cancel()`. `run`/`FutureOr`,
`RunContext` (ohne Locale) und die Web-Chunking-Regel bleiben gültig. Der Server führt
`longRunning`-Tools über den Job-Endpunkt aus (202/GET/DELETE) statt sie abzulehnen. Siehe
[`15-jobs.md`](../spec/15-jobs.md) (JOB-001…020).

