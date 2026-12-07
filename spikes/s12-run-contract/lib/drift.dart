import 'dart:async';

void busy(Duration d) {
  final sw = Stopwatch()..start();
  while (sw.elapsed < d) {}
}

/// Synchrone Last: blockiert den Event-Loop komplett.
Future<void> syncBlock(Duration d) async => busy(d);

/// Kooperative Last: je 1 ms Arbeit, alle 5 Schritte ein Yield.
Future<void> cooperative(Duration d) async {
  final sw = Stopwatch()..start();
  var n = 0;
  while (sw.elapsed < d) {
    busy(const Duration(milliseconds: 1));
    if (++n % 5 == 0) await Future<void>.delayed(Duration.zero);
  }
}

/// Groesster Abstand zweier Timer-Ticks (Soll = [tick]) waehrend [workload].
Future<int> maxTimerGapMs(Future<void> Function() workload,
    {Duration tick = const Duration(milliseconds: 50)}) async {
  final sw = Stopwatch()..start();
  var last = sw.elapsedMilliseconds;
  var maxGap = 0;
  final t = Timer.periodic(tick, (_) {
    final now = sw.elapsedMilliseconds;
    if (now - last > maxGap) maxGap = now - last;
    last = now;
  });
  await Future<void>.delayed(tick * 2);
  await workload();
  await Future<void>.delayed(tick * 2);
  t.cancel();
  return maxGap;
}
