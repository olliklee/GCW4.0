# Spike S-12: Ein Lauf-Vertrag statt JobTool

Hinweis: KI-unterstützter Entwurf, nicht reviewt
Status: Vorschlag · Datum: 2026-12-02 · Betrifft: Q1, Q2, U3, P2, P4 (ADR-0024, ADR-0034, ADR-0042)
Wegwerfcode, eigenes Paket (`pubspec.yaml`), nur `test` und `fake_async` (dart.dev). Nicht Teil der App.

## Frage
Kann „lang laufend“ eine Eigenschaft jedes Tools sein (ohne `JobTool`, ohne Eingriff ins Tool, wenn ein Algorithmus
langsamer oder schneller wird), mit zentraler Steuerung: stilles Rechnen, Fortschritt nach 500 ms, Abbruch, Live/Manuell,
Weiterlaufen im Hintergrund?

## Aufbau
| Datei | Inhalt |
|---|---|
| `lib/run.dart` | Vertrag (`RunEvent`, `RunContext`), `RunController`, `shouldSwitchToManual`, `ToolSession` (kein Flutter-Import) |
| `lib/drift.dart` | Messhelfer (Timer-Abstand bei sync/kooperativer Last), läuft auf VM und Web |
| `test/run_test.dart` | 9 Tests, `fake_async`, laufen auf VM **und** Edge |
| `test/web_drift_test.dart` | Web: Timer-Abstand und kooperativer Abbruch |
| `bin/bench.dart` | VM-Messungen (Isolate.run, Fehler, kill, Timer-Abstand) |

Befehle (aus diesem Ordner, Session-PATH nach `uebergabe.md` Abschnitt 0.2):
`dart pub get` · `dart analyze` · `dart test -p vm test/run_test.dart` · `dart run bin/bench.dart` ·
`$env:CHROME_EXECUTABLE='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'; dart test -p chrome`

## Messwerte (Windows x64, Dart 3.14.0 VM, JIT, ein Lauf)
| Messung | Ergebnis |
|---|---|
| `Isolate.run` leere Closure, 100 Läufe | Median 0,28 ms, p95 0,53 ms |
| `Isolate.run` mit 1 MB Argument (Closure-Capture) und 1 MB Ergebnis, 100 Läufe | Median 1,84 ms, p95 4,07 ms |
| `Isolate.spawn` bis erstes Lebenszeichen, 20 Läufe | Median 0,31 ms, p95 8,85 ms |
| `kill(immediate)` bis `onExit`, Endlosschleife, 20 Läufe | Median 0,06 ms, p95 0,16 ms |
| kooperativ `cancel()` bis Schleifenende, 20 Läufe (Slice 8 ms) | Median 0,07 ms, p95 0,17 ms (siehe Grenzen) |
| VM: Timer-Tick 50 ms, **sync 2 s** Block | größter Abstand **2048 ms** |
| VM: Timer-Tick 50 ms, kooperativ 2 s (Yield alle 5 ms Arbeit) | größter Abstand 62 ms |
| Edge: Timer-Tick 50 ms, **sync 1 s** Block | größter Abstand **1001 ms** |
| Edge: Timer-Tick 50 ms, kooperativ 1 s | größter Abstand 59 ms |
| Edge: kooperative Schleife, `cancel()` nach 100 ms | 88 Iterationen, Schleife beendet sich selbst |

Nicht sendbar (echte Fehlermeldung, VM): Closure mit `ReceivePort` →
`Invalid argument(s): Illegal argument in isolate message: object is unsendable - Library:'dart:isolate' Class: _ReceivePortImpl ...`.
Klasse mit `RandomAccessFile` (native Ressource) → gleiche Fehlerart; genannt wird dort eine interne `_ReceivePortImpl`
(nicht das `RandomAccessFile` selbst). Der Fehler kommt zur Laufzeit, nicht beim Analysieren.

## Antworten auf die fünf Fragen
1. **Langlaufen als Eigenschaft.** Ja. Eine Signatur `FutureOr<Object> run(values, ctx)`; der Controller unterscheidet sync-Wert,
   `Future` und `Stream<RunEvent>` zur Laufzeit (Tests 1–4). Dasselbe Tool-Gerüst funktioniert, wenn der Algorithmus später
   langsamer wird: Er ruft zusätzlich `ctx.checkpoint()`/`ctx.progress(...)`, die Signatur bleibt. Alle Funktionen dürfen sie
   ignorieren. `JobTool` entfällt. Einseitig langsame Tools (Hash/Krypto brechen) sind schlicht Tools, deren `run` für diese
   Richtung checkpoint/progress nutzt.
2. **Idee A vs. B.** A (sync zuerst, nach 500 ms Fortschritt + Abbrechen) ist umgesetzt und getestet (`running` → nach 500 ms
   `runningVisible`). Ein sync-Wert endet im selben Aufruf, ohne sichtbaren Zwischenzustand, der Timer wird verworfen
   (Test 1). B (alles asynchron) bringt keinen Gewinn: Ein Async-Rahmen um sync Code löst das Blockieren nicht (siehe
   Messwerte, 2048 ms). Ein Tool darf selbst Fortschritt senden, der Rahmen übernimmt es sofort in den Zustand, zeigt ihn
   aber erst ab 500 ms (Test 3).
3. **Fortschritt.** `RunProgress(done, total?)`: `total == null` = unbestimmt (`progressIndeterminate()`), Abbruch braucht keine
   Schritte (Test „Abbruch ohne Schritte“). Visualisierung: `LinearProgressIndicator` ohne `value` ist die laufende Leiste;
   laut [api.flutter.dev](https://api.flutter.dev/flutter/material/LinearProgressIndicator-class.html) gilt `value: null` als
   unbestimmt; Stil über `ProgressIndicatorTheme` (2024-Look, `year2023` ist deprecated, `trackGap`, `stopIndicatorColor`).
   Auf dieser Seite steht kein eigener Indeterminate-Stil (z. B. „wavy“); Empfehlung: Linear ohne `value`, Abbrechen daneben. Die Zustandsseite ist visualisierungsunabhängig:
   `progress == null || isIndeterminate` → unbestimmt, sonst `done/total`.
4. **Button zentral entscheidbar.** Ja, als reine Funktion `shouldSwitchToManual(lastDurations)` plus `ToolSession`: Live mit
   Debounce 250 ms; ab zwei Läufen ≥ 500 ms (oder einem ≥ 2 s) wechselt die Sitzung auf manuell, der Rahmen markiert `stale`
   statt zu rechnen (Test „Sitzung“). Ein einzelner langsamer Lauf (JIT, Kaltstart) schaltet nicht um. Wirkt der erste Lauf
   sync und blockiert 3 s, merkt der Rahmen das erst danach; deshalb optional ein Tool-Hinweis `expensive` (nicht gebaut).
5. **Hintergrund beim Tab-Wechsel.** Nötig ist nur: `RunController` gehört der Tab-Sitzung (`Map<tabId, ToolSession>`), das Widget
   hört per `states` zu und liest beim Anhängen `controller.state`. Entsorgt man das Widget, endet nur das Zuhören
   (Test „Lauf geht weiter ohne Zuhörer“: Lauf wird sichtbar, fertig, Zustand beim erneuten Anhängen da). Auf VM/Web läuft
   der Lauf im Main-Isolate weiter, kooperativ in Scheiben.

## Entscheidungsvorschlag
Ein Vertrag; `JobTool`, `Stream<JobEvent>`-Pflicht, Ein-/Zwei-Formen-Aufteilung (ADR-0034) und eigene Job-Seite entfallen.
Der Stream bleibt als **optionale** Rückgabeform. Zentral: `RunController` je Sitzung, `ToolSession` (Modus live/manuell).
```dart
sealed class RunEvent { const RunEvent(); }
final class RunProgress extends RunEvent { RunProgress(int done, {int? total, Object? value}); } // total null = unbestimmt
final class RunPartial  extends RunEvent { RunPartial(Object output); }
final class RunDone     extends RunEvent { RunDone(Object output); }
final class RunError    extends RunEvent { RunError(Object error, [StackTrace? s]); }
final class RunCancelled implements Exception {}       // von checkpoint() geworfen -> Zustand cancelled

final class RunContext {
  bool get isCancelled;
  void progress(int done, int total);
  void progressIndeterminate([int done = 0]);
  Future<void> checkpoint();   // yieldet alle ~8 ms, wirft RunCancelled nach cancel()
}
// Rückgabe: sync Wert | Future | Stream<RunEvent>
typedef RunFunction = FutureOr<Object> Function(Map<String, Object?> values, RunContext ctx);

enum RunPhase { idle, running, runningVisible, done, error, cancelled }
class RunController {                       // gehört der Tab-Sitzung, kein Flutter
  RunController({Duration threshold = const Duration(milliseconds: 500), DateTime Function()? now});
  RunState get state;  Stream<RunState> get states;  List<Duration> get durations;
  void start(RunFunction fn, Map<String, Object?> values);  void cancel();
}
bool shouldSwitchToManual(List<Duration> last, {Duration threshold, Duration hardLimit, int slowRuns = 2});
class ToolSession { RunMode mode; bool stale; void inputChanged(Map<String, Object?> v); void runNow(); }
```
Die Rückkehr in den Live-Modus (Nutzer schaltet um) und `expensive`-Hinweis sind nicht gebaut.

## Ehrliche Grenzen
- **Sync-Code ist nicht unterbrechbar**: 2 s Block = 2048 ms ohne Timer, Fortschritt und Abbrechen können nicht erscheinen
  (VM wie Web, Edge 1001 ms bei 1 s). Das ist Dart-Semantik, kein Fehler des Vertrags. Abhilfe: `async` + `checkpoint()` im Tool
  oder Isolate (nur VM).
- **Kooperativer Abbruch** greift nur an `checkpoint()`; Worst-Case-Latenz = Slice (8 ms) plus Länge eines Rechenschritts.
  Die gemessenen 0,07 ms sind verzerrt (Messung startet, wenn die Schleife gerade wartet), nicht als Garantie lesen.
- **Isolate.run ist nicht abbrechbar** (kein Handle); harter Abbruch braucht `Isolate.spawn` + `kill` (0,06 ms gemessen, Endlosschleife
  wurde beendet). Isolates kosten 0,3 ms leer, ~1,8 ms mit 1 MB: für Tools ab ca. 50 ms lohnend, aber nur VM/Server.
- **Web**: keine Isolates (dart.dev). `compute` läuft dort im aktuellen Event-Loop (api.flutter.dev). Dort bleibt nur Kooperatives
  (gemessen: Timer fließen, Abbruch wirkt).
- Debounce und `shouldSwitchToManual` sind Startwerte, nicht kalibriert (kein Nutzertest, kein Gerätemix, nur ein Rechner).
- Durationen unter `fake_async` sind virtuell; die Echtzeitwerte stammen aus `bin/bench.dart` und den zwei Echtzeittests.

## Unverifiziert
- M3-Alternativen: nur die Seite `LinearProgressIndicator` geprüft (gekürzt, selektiv gelesen); `CircularProgressIndicator` und
  Material-3-Expressive-Varianten nicht geprüft. Vor Festlegung der UI nachsehen.
- Ob `Isolate.run` im Web-Compiler als Symbol existiert: dart.dev sagt nur „no isolates on web“; nicht gegen API-Referenz geprüft.
- Android/iOS-Geräte, AOT-Release (Timings dort anders), mehrere parallele Tabs mit Last.
- Zusammenwirken mit Flutter-Widgets (`ChangeNotifier`-Adapter) nicht gebaut.

Geöffnete Quellen: https://dart.dev/language/concurrency (Abschnitt „Concurrency on the web“, Sendbarkeit),
https://api.flutter.dev/flutter/foundation/compute.html (Web: aktueller Event-Loop; nativ = `Isolate.run`).

## Ergebnis
1. Ein Vertrag `FutureOr<Object> run(values, ctx)` (+ optional Stream) trägt sync, async, Fortschritt und Abbruch; `JobTool` entfällt.
2. Zentrales 500-ms-Verhalten, Abbruch, Live→Manuell und Hintergrundlauf pro Tab-Sitzung sind per 9 Tests grün (VM und Edge).
3. Sync-Code bleibt unterbrechbar nur durch Ende (2048 ms Blockade); lange Tools müssen `checkpoint()` nutzen, im Web gibt es nur das.
4. Isolates (VM): 0,3 ms Overhead, hart abbrechbar, aber nicht im Web: als optionaler Adapter, nicht im Vertrag.
5. Offen: M3-Visualisierung prüfen, Schwellen kalibrieren, Flutter-Adapter bauen.
