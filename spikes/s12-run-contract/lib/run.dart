/// Spike S-12: ein Lauf-Vertrag fuer alle Tools (kein Flutter-Import).
library;

import 'dart:async';

typedef ToolOutput = Object;

// ---------------------------------------------------------------- Ereignisse
sealed class RunEvent {
  const RunEvent();
}

/// `total == null` = unbestimmt. `value` = optionales Teilergebnis zum Schritt.
final class RunProgress extends RunEvent {
  final int done;
  final int? total;
  final Object? value;
  const RunProgress(this.done, {this.total, this.value});
  bool get isIndeterminate => total == null;
}

final class RunPartial extends RunEvent {
  final ToolOutput output;
  const RunPartial(this.output);
}

final class RunDone extends RunEvent {
  final ToolOutput output;
  const RunDone(this.output);
}

final class RunError extends RunEvent {
  final Object error;
  final StackTrace? stack;
  const RunError(this.error, [this.stack]);
}

/// Wird von `checkpoint()` geworfen; der Controller macht daraus `cancelled`.
final class RunCancelled implements Exception {
  const RunCancelled();
}

// ------------------------------------------------------------------ Kontext
/// Das Einzige, was ein Tool vom Host braucht. Gleicher Koerper fuer sync,
/// Future und Stream. Ein Tool, das nichts davon nutzt, laeuft unveraendert.
final class RunContext {
  RunContext(this._emit, {this.slice = const Duration(milliseconds: 8)});
  final void Function(RunEvent) _emit;
  final Duration slice;
  final Stopwatch _sinceYield = Stopwatch()..start();
  bool _cancelled = false;

  bool get isCancelled => _cancelled;
  void progress(int done, int total) => _emit(RunProgress(done, total: total));
  void progressIndeterminate([int done = 0]) => _emit(RunProgress(done));

  /// Kooperativer Haltepunkt: gibt dem Event-Loop alle `slice` ms Luft
  /// (Timer, Abbruch, Zeichnen) und wirft [RunCancelled] nach Abbruch.
  Future<void> checkpoint() async {
    if (_cancelled) throw const RunCancelled();
    if (_sinceYield.elapsedMilliseconds >= slice.inMilliseconds) {
      await Future<void>.delayed(Duration.zero);
      _sinceYield.reset();
      if (_cancelled) throw const RunCancelled();
    }
  }
}

/// Rueckgabe: [ToolOutput] | Future<ToolOutput> | Stream<RunEvent>.
typedef RunFunction = FutureOr<Object> Function(
    Map<String, Object?> values, RunContext ctx);

// --------------------------------------------------------------- Controller
enum RunPhase { idle, running, runningVisible, done, error, cancelled }

final class RunState {
  final RunPhase phase;
  final RunProgress? progress;
  final Object? partial;
  final Object? output;
  final Object? error;
  const RunState(this.phase,
      {this.progress, this.partial, this.output, this.error});
  bool get isFinished =>
      phase == RunPhase.done ||
      phase == RunPhase.error ||
      phase == RunPhase.cancelled;
  RunState _with({RunPhase? phase, RunProgress? progress, Object? partial}) =>
      RunState(phase ?? this.phase,
          progress: progress ?? this.progress,
          partial: partial ?? this.partial);
}

/// Gehoert der Sitzung (Tab), nicht dem Widget. Wer zuhoert, ist egal.
class RunController {
  RunController({
    this.threshold = const Duration(milliseconds: 500),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration threshold;
  final DateTime Function() _now;
  final _states = StreamController<RunState>.broadcast();
  RunState _state = const RunState(RunPhase.idle);
  final List<Duration> durations = []; // Laufzeiten (Abbruch = Untergrenze)
  int _id = 0;
  Timer? _timer;
  RunContext? _ctx;
  StreamSubscription<RunEvent>? _sub;
  DateTime? _started;

  RunState get state => _state; // aktueller Stand fuer spaetes Anhaengen
  Stream<RunState> get states => _states.stream;
  Duration get elapsed => _started == null ? Duration.zero : _now().difference(_started!);

  void start(RunFunction fn, Map<String, Object?> values) {
    if (_state.phase == RunPhase.running ||
        _state.phase == RunPhase.runningVisible) {
      _record();
    }
    _teardown();
    final id = ++_id;
    _started = _now();
    final ctx = RunContext((e) => _onEvent(id, e));
    _ctx = ctx;
    _set(const RunState(RunPhase.running));
    _timer = Timer(threshold, () {
      if (id == _id && _state.phase == RunPhase.running) {
        _set(_state._with(phase: RunPhase.runningVisible));
      }
    });
    try {
      final r = fn(values, ctx);
      if (r is Stream<RunEvent>) {
        _sub = r.listen((e) => _onEvent(id, e),
            onError: (Object e, StackTrace s) => _onEvent(id, RunError(e, s)),
            onDone: () => _onEvent(id,
                RunError(StateError('Stream ohne RunDone beendet'))));
      } else if (r is Future<Object>) {
        r.then((v) => _onEvent(id, RunDone(v)),
            onError: (Object e, StackTrace s) => _onEvent(id, RunError(e, s)));
      } else {
        _onEvent(id, RunDone(r));
      }
    } catch (e, s) {
      _onEvent(id, RunError(e, s));
    }
  }

  void cancel() {
    if (_state.isFinished || _state.phase == RunPhase.idle) return;
    _ctx?._cancelled = true;
    _finish(const RunState(RunPhase.cancelled));
  }

  void _onEvent(int id, RunEvent e) {
    if (id != _id || _state.isFinished) return; // alte/fertige Laeufe ignorieren
    switch (e) {
      case RunProgress():
        _set(_state._with(progress: e, partial: e.value));
      case RunPartial(:final output):
        _set(_state._with(partial: output));
      case RunDone(:final output):
        _finish(RunState(RunPhase.done, output: output));
      case RunError(:final error):
        _finish(error is RunCancelled
            ? const RunState(RunPhase.cancelled)
            : RunState(RunPhase.error, error: error));
    }
  }

  void _finish(RunState s) {
    _record();
    _teardown();
    _set(s);
  }

  void _record() {
    if (_started != null) durations.add(elapsed);
    _started = null;
  }

  void _teardown() {
    _timer?.cancel();
    _timer = null;
    _sub?.cancel();
    _sub = null;
    _ctx?._cancelled = true; // Vorgaenger-Lauf kooperativ beenden
  }

  void _set(RunState s) {
    _state = s;
    if (!_states.isClosed) _states.add(s);
  }
}

// ----------------------------------------- Live/Manuell (rein + Sitzung)
/// Reine Entscheidung: Wechsel auf manuelles Ausfuehren?
/// Ja, wenn der letzte Lauf >= [hardLimit] oder die letzten [slowRuns] Laeufe
/// alle >= [threshold] dauerten.
bool shouldSwitchToManual(
  List<Duration> lastDurations, {
  Duration threshold = const Duration(milliseconds: 500),
  Duration hardLimit = const Duration(seconds: 2),
  int slowRuns = 2,
}) {
  if (lastDurations.isEmpty) return false;
  if (lastDurations.last >= hardLimit) return true;
  if (lastDurations.length < slowRuns) return false;
  return lastDurations
      .sublist(lastDurations.length - slowRuns)
      .every((d) => d >= threshold);
}

enum RunMode { live, manual }

/// Eine Tool-Sitzung (Tab): besitzt Controller, Werte und Modus.
class ToolSession {
  ToolSession(this.fn,
      {RunController? controller,
      this.debounce = const Duration(milliseconds: 250)})
      : controller = controller ?? RunController() {
    this.controller.states.listen(_onState);
  }
  final RunFunction fn;
  final RunController controller;
  final Duration debounce;
  RunMode mode = RunMode.live;
  bool stale = false; // manuell: Eingabe geaendert, noch nicht gerechnet
  Map<String, Object?> values = const {};
  Timer? _debounce;

  void inputChanged(Map<String, Object?> v) {
    values = v;
    if (mode == RunMode.live) {
      _debounce?.cancel();
      _debounce = Timer(debounce, runNow);
    } else {
      stale = true;
    }
  }

  void runNow() {
    stale = false;
    controller.start(fn, values);
  }

  void _onState(RunState s) {
    final inFlight = s.phase == RunPhase.runningVisible
        ? [...controller.durations, controller.threshold]
        : controller.durations;
    if (s.isFinished || s.phase == RunPhase.runningVisible) {
      if (shouldSwitchToManual(inFlight, threshold: controller.threshold)) {
        mode = RunMode.manual;
      }
    }
  }
}
