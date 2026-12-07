// VM-Messungen fuer S-12. Start: dart run bin/bench.dart
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:s12_run_contract/drift.dart';
import 'package:s12_run_contract/run.dart';

String stats(List<double> xs) {
  xs.sort();
  final med = xs[xs.length ~/ 2];
  final p95 = xs[(xs.length * 0.95).ceil() - 1];
  return 'median ${med.toStringAsFixed(2)} ms, p95 ${p95.toStringAsFixed(2)} ms, n=${xs.length}';
}

Future<List<double>> time(int n, Future<void> Function() f) async {
  final r = <double>[];
  for (var i = 0; i < n; i++) {
    final sw = Stopwatch()..start();
    await f();
    r.add(sw.elapsedMicroseconds / 1000);
  }
  return r;
}

void spin(SendPort p) {
  p.send('started');
  while (true) {}
}

class Holder {
  final RandomAccessFile file;
  Holder(this.file);
  int get v => file.hashCode;
}

Future<void> main() async {
  // (d1) Isolate.run Latenz
  print('Isolate.run leer:   ${stats(await time(100, () => Isolate.run(() => 1)))}');
  final data = Uint8List(1 << 20);
  print('Isolate.run 1 MB:   ${stats(await time(100, () async {
    await Isolate.run(() => Uint8List.fromList(data));
  }))}');

  // (d2) nicht sendbar
  final port = ReceivePort();
  try {
    await Isolate.run(() => port.sendPort.hashCode + port.hashCode);
  } catch (e) {
    print('ReceivePort-Capture: ${e.toString().split('\n').first}');
  }
  port.close();
  final h = Holder(File('pubspec.yaml').openSync());
  try {
    await Isolate.run(() => h.v);
  } catch (e) {
    print('Klasse mit RandomAccessFile: ${e.toString().split('\n').first}');
  }
  h.file.closeSync();

  // (d3) harter Abbruch: spawn + kill
  final kill = <double>[], spawn = <double>[];
  for (var i = 0; i < 20; i++) {
    final ready = ReceivePort(), exit = ReceivePort();
    final sw = Stopwatch()..start();
    final iso = await Isolate.spawn(spin, ready.sendPort, onExit: exit.sendPort);
    await ready.first.timeout(const Duration(seconds: 5));
    spawn.add(sw.elapsedMicroseconds / 1000);
    sw.reset();
    iso.kill(priority: Isolate.immediate);
    await exit.first.timeout(const Duration(seconds: 5));
    kill.add(sw.elapsedMicroseconds / 1000);
    ready.close();
    exit.close();
  }
  print('spawn bis erstes Lebenszeichen: ${stats(spawn)}');
  print('kill(immediate) bis onExit (Endlosschleife): ${stats(kill)}');

  // (d3b) kooperativ: cancel() bis Schleifenende
  final coop = <double>[];
  for (var i = 0; i < 20; i++) {
    final c = RunController();
    final end = Completer<int>();
    final sw = Stopwatch();
    Future<Object> loop(Map<String, Object?> v, RunContext x) async {
      try {
        while (true) {
          await x.checkpoint();
          busy(const Duration(milliseconds: 1));
        }
      } finally {
        end.complete(sw.elapsedMicroseconds);
      }
    }

    c.start(loop, {});
    await Future<void>.delayed(const Duration(milliseconds: 30));
    sw.start();
    c.cancel();
    coop.add(await end.future / 1000);
  }
  print('kooperativ cancel() bis Schleifenende (slice 8 ms): ${stats(coop)}');

  // (d4) Sync-Block 2 s
  final gap = await maxTimerGapMs(() => syncBlock(const Duration(seconds: 2)));
  print('Timer-Tick 50 ms, sync 2 s Block: max Abstand $gap ms');
  final gapC = await maxTimerGapMs(() => cooperative(const Duration(seconds: 2)));
  print('Timer-Tick 50 ms, kooperativ 2 s: max Abstand $gapC ms');
  exit(0);
}
