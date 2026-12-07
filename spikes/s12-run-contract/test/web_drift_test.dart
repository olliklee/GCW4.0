@TestOn('browser')
library;

import 'package:s12_run_contract/drift.dart';
import 'package:s12_run_contract/run.dart';
import 'package:test/test.dart';

void main() {
  test('Web: sync 1 s blockiert Timer, kooperativ nicht', () async {
    final syncGap =
        await maxTimerGapMs(() => syncBlock(const Duration(seconds: 1)));
    final coopGap =
        await maxTimerGapMs(() => cooperative(const Duration(seconds: 1)));
    // ignore: avoid_print
    print('WEB maxTimerGap sync=${syncGap}ms cooperative=${coopGap}ms (Tick 50)');
    expect(syncGap, greaterThan(900));
    expect(coopGap, lessThan(300));
  });

  test('Web: kooperative Schleife ist abbrechbar', () async {
    var iterations = 0;
    var ended = false;
    Future<Object> loop(Map<String, Object?> v, RunContext c) async {
      try {
        while (true) {
          await c.checkpoint();
          iterations++;
          busy(const Duration(milliseconds: 1));
        }
      } finally {
        ended = true;
      }
    }

    final c = RunController();
    c.start(loop, {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    c.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // ignore: avoid_print
    print('WEB cancel: iterations=$iterations ended=$ended');
    expect(c.state.phase, RunPhase.cancelled);
    expect(ended, isTrue);
  });
}
