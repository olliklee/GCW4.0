import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:s12_run_contract/run.dart';
import 'package:test/test.dart';

const ms = Duration(milliseconds: 1);
Duration d(int n) => Duration(milliseconds: n);

// Tool-Funktionen (explizit getypt, damit async* als Stream<RunEvent> gilt).
Object syncTool(Map<String, Object?> v, RunContext c) => 'rot13';
Future<Object> delayed(int n) => Future<Object>.delayed(d(n), () => 'ok');
Future<Object> after400(Map<String, Object?> v, RunContext c) => delayed(400);
Future<Object> after600(Map<String, Object?> v, RunContext c) => delayed(600);
Future<Object> indeterminate(Map<String, Object?> v, RunContext c) async {
  c.progressIndeterminate();
  await Future<void>.delayed(d(700));
  return 'found';
}

Stream<RunEvent> determinate(Map<String, Object?> v, RunContext c) async* {
  for (var i = 1; i <= 4; i++) {
    await Future<void>.delayed(d(200));
    yield RunProgress(i, total: 4, value: 'part$i');
  }
  yield const RunDone('stream-ok');
}

Future<Object> failing(Map<String, Object?> v, RunContext c) async {
  await Future<void>.delayed(d(700));
  throw const FormatException('Division durch Null');
}

/// Ein Testlauf unter fake_async mit eingespeister Uhr.
T fake<T>(T Function(FakeAsync fa, RunController c, List<RunPhase> seen) body) {
  late T result;
  fakeAsync((fa) {
    final clock = fa.getClock(DateTime(2026));
    final c = RunController(now: clock.now);
    final seen = <RunPhase>[];
    c.states.listen((s) => seen.add(s.phase));
    result = body(fa, c, seen);
  });
  return result;
}

void main() {
  test('sofort fertig (sync): nie sichtbar, kein Timer uebrig', () {
    fake((fa, c, seen) {
      c.start(syncTool, {});
      fa.flushMicrotasks();
      expect(seen, [RunPhase.running, RunPhase.done]);
      expect(c.state.output, 'rot13');
      expect(fa.pendingTimers, isEmpty);
    });
  });

  test('Future 400 ms: still; 600 ms: Fortschritt sichtbar', () {
    fake((fa, c, seen) {
      c.start(after400, {});
      fa.elapse(d(400));
      expect(seen, [RunPhase.running, RunPhase.done]);
      expect(c.durations.single, d(400));
    });
    fake((fa, c, seen) {
      c.start(after600, {});
      fa.elapse(d(600));
      expect(seen,
          [RunPhase.running, RunPhase.runningVisible, RunPhase.done]);
      expect(c.durations.single, d(600));
    });
  });

  test('Stream mit bestimmtem Fortschritt und Teilergebnis', () {
    fake((fa, c, seen) {
      c.start(determinate, {});
      fa.elapse(d(300));
      expect(c.state.phase, RunPhase.running); // < 500 ms still
      expect(c.state.progress!.done, 1);
      fa.elapse(d(400)); // t = 700
      expect(c.state.phase, RunPhase.runningVisible);
      expect(c.state.progress!.done, 3);
      expect(c.state.progress!.total, 4);
      expect(c.state.partial, 'part3');
      fa.elapse(d(300));
      expect(c.state.output, 'stream-ok');
    });
  });

  test('unbestimmter Fortschritt (Future-Koerper nutzt ctx)', () {
    fake((fa, c, seen) {
      c.start(indeterminate, {});
      fa.elapse(d(600));
      expect(c.state.phase, RunPhase.runningVisible);
      expect(c.state.progress!.isIndeterminate, isTrue);
      fa.elapse(d(200));
      expect(c.state.output, 'found');
    });
  });

  test('Fehler: sync, async und nach sichtbarem Lauf', () {
    fake((fa, c, seen) {
      c.start((v, ctx) => throw StateError('sync'), {});
      expect(c.state.phase, RunPhase.error);
      c.start(failing, {});
      fa.elapse(d(800));
      expect(seen.last, RunPhase.error);
      expect(seen, contains(RunPhase.runningVisible));
      expect(c.state.error, isA<FormatException>());
    });
  });

  test('Abbruch ohne Schritte (kooperativ, Echtzeit)', () async {
    var iterations = 0;
    var ended = false;
    Future<Object> busy(Map<String, Object?> v, RunContext c) async {
      try {
        while (true) {
          await c.checkpoint();
          iterations++;
          final sw = Stopwatch()..start();
          while (sw.elapsedMicroseconds < 1000) {}
        }
      } finally {
        ended = true;
      }
    }

    final c = RunController();
    c.start(busy, {});
    await Future<void>.delayed(d(60));
    expect(iterations, greaterThan(10));
    c.cancel();
    expect(c.state.phase, RunPhase.cancelled);
    await Future<void>.delayed(d(40));
    expect(ended, isTrue); // Schleife hat sich selbst beendet
    final n = iterations;
    await Future<void>.delayed(d(40));
    expect(iterations, n);
  });

  test('shouldSwitchToManual', () {
    expect(shouldSwitchToManual([]), isFalse);
    expect(shouldSwitchToManual([d(900)]), isFalse); // Ausreisser
    expect(shouldSwitchToManual([d(900), d(700)]), isTrue);
    expect(shouldSwitchToManual([d(900), d(100)]), isFalse);
    expect(shouldSwitchToManual([d(50), d(2500)]), isTrue); // hardLimit
    expect(shouldSwitchToManual([d(10), d(20), d(30)]), isFalse);
  });

  test('Sitzung: live mit Debounce, langsam -> manuell', () {
    fakeAsync((fa) {
      final clock = fa.getClock(DateTime(2026));
      final s = ToolSession(after600,
          controller: RunController(now: clock.now));
      s.inputChanged({'a': 1});
      s.inputChanged({'a': 2}); // Debounce: nur ein Lauf
      fa.elapse(d(250));
      expect(s.controller.state.phase, RunPhase.running);
      fa.elapse(d(700));
      expect(s.controller.state.phase, RunPhase.done);
      expect(s.mode, RunMode.live); // ein Lauf = noch Ausreisser
      s.inputChanged({'a': 3});
      fa.elapse(d(250 + 500));
      expect(s.mode, RunMode.manual); // 2. Lauf erreicht 500 ms
      fa.elapse(d(500));
      s.inputChanged({'a': 4});
      fa.elapse(d(1000));
      expect(s.stale, isTrue); // kein Auto-Lauf mehr
      expect(s.controller.state.phase, RunPhase.done);
      s.runNow();
      expect(s.stale, isFalse);
      fa.elapse(d(700));
    });
  });

  test('Lauf geht weiter ohne Zuhoerer (Tab nicht sichtbar)', () {
    fakeAsync((fa) {
      final sessions = <String, ToolSession>{}; // "Tab-Verwaltung"
      final a = sessions['tabA'] = ToolSession(
          (v, c) => Future<Object>.delayed(d(1000), () => 'fertig'),
          controller: RunController(now: fa.getClock(DateTime(2026)).now));
      final seen = <RunPhase>[];
      var sub = a.controller.states.listen((s) => seen.add(s.phase));
      a.runNow();
      fa.elapse(d(300));
      sub.cancel(); // Widget wird entsorgt (Tab-Wechsel)
      fa.elapse(d(500));
      expect(a.controller.state.phase, RunPhase.runningVisible);
      // Wieder anhaengen: aktueller Stand per Getter, Rest per Stream.
      final seen2 = <RunPhase>[a.controller.state.phase];
      sub = a.controller.states.listen((s) => seen2.add(s.phase));
      fa.elapse(d(300));
      expect(seen2, [RunPhase.runningVisible, RunPhase.done]);
      expect(sessions['tabA']!.controller.state.output, 'fertig');
      expect(seen, [RunPhase.running]); // alter Zuhoerer sah nichts mehr
      sub.cancel();
    });
  });
}
