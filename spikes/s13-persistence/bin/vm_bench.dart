import 'dart:convert';
import 'dart:io';
import '../lib/common.dart';

String f(Duration d) => (d.inMicroseconds / 1000).toStringAsFixed(1);

Future<Duration> time(Future<void> Function() fn) async {
  final sw = Stopwatch()..start();
  await fn();
  return sw.elapsed;
}

Future<void> atomicWrite(File target, String text) async {
  final tmp = File('${target.path}.tmp');
  await tmp.writeAsString(text, flush: true);
  await tmp.rename(target.path); // ersetzt auf Windows eine vorhandene Datei
}

Future<void> main(List<String> args) async {
  final sizes = args.isEmpty ? [1000, 10000, 50000] : args.map(int.parse).toList();
  print('## memory fake: ms je add (Mittel aus 5) bei Bestand N');
  print('| N | add mit reload | add ohne reload | load alle |');
  for (final n in sizes) {
    final h = HistoryLike(InMemoryKeyValueStore());
    await h.prefill(n);
    final tl = await time(h.load);
    final a = await time(() async { for (var k = 0; k < 5; k++) { await h.add(n + k); } });
    final b = await time(() async { for (var k = 0; k < 5; k++) { await h.add(n + 10 + k, reload: false); } });
    print('| $n | ${f(a ~/ 5)} | ${f(b ~/ 5)} | ${f(tl)} |');
  }
  final root = Directory.systemTemp.createTempSync('s13_');
  try {
    print('## files (${Platform.operatingSystem}), Gesamt-ms bzw. ms je Operation');
    print('| N | Variante | N schreiben | load alle | add+reload (je) | add ohne reload (je) |');
    for (final n in sizes) {
      for (final atomic in [false, true]) {
        final dir = Directory('${root.path}/f$n$atomic')..createSync();
        Future<void> w(File t, String s) => atomic ? atomicWrite(t, s) : t.writeAsString(s);
        File rec(int i) => File('${dir.path}/e$i.json');
        final index = File('${dir.path}/index.json');
        final tw = await time(() async {
          for (var i = 0; i < n; i++) { await w(rec(i), makeRecord(i)); }
          await w(index, jsonEncode([for (var i = n - 1; i >= 0; i--) 'e$i']));
        });
        Future<int> load() async {
          final ids = (jsonDecode(await index.readAsString()) as List).cast<String>();
          var c = 0;
          for (final id in ids) {
            final d = jsonDecode(await File('${dir.path}/$id.json').readAsString());
            if (d is Map && d['v'] == 1) c++;
          }
          return c;
        }
        final tl = await time(load);
        final reps = n >= 50000 ? 2 : 3;
        final ta = await time(() async {
          for (var k = 0; k < reps; k++) {
            await w(rec(n + k), makeRecord(n + k));
            final ids = (jsonDecode(await index.readAsString()) as List).cast<String>();
            await w(index, jsonEncode(['e${n + k}', ...ids]));
            await load();
          }
        });
        final tb = await time(() async {
          for (var k = 0; k < reps; k++) {
            await w(rec(n + 10 + k), makeRecord(n + 10 + k));
            final ids = (jsonDecode(await index.readAsString()) as List).cast<String>();
            await w(index, jsonEncode(['e${n + 10 + k}', ...ids]));
          }
        });
        print('| $n | 1 Datei/Satz ${atomic ? "atomar tmp+rename" : "direkt"} | ${f(tw)} | ${f(tl)} | ${f(ta ~/ reps)} | ${f(tb ~/ reps)} |');
        dir.deleteSync(recursive: true);
      }
    }
    print('## JSONL (1 Datei): append je Satz, Voll-Lesen, atomares Neuschreiben');
    print('| N | N anhaengen (offen, flush je Zeile) | append je Zeile | Voll-Lesen+Decode | atomar neu schreiben (tmp+rename) |');
    for (final n in sizes) {
      final file = File('${root.path}/h$n.jsonl');
      final raf = file.openSync(mode: FileMode.append);
      final tw = await time(() async {
        for (var i = 0; i < n; i++) { raf.writeStringSync('${makeRecord(i)}\n'); raf.flushSync(); }
      });
      final t1 = await time(() async { raf.writeStringSync('${makeRecord(n)}\n'); raf.flushSync(); });
      raf.closeSync();
      final tr = await time(() async {
        var c = 0;
        for (final line in await file.readAsLines()) { if (jsonDecode(line) is Map) c++; }
      });
      final text = await file.readAsString();
      final tat = await time(() => atomicWrite(File('${root.path}/h$n.new'), text));
      print('| $n | ${f(tw)} | ${f(t1)} | ${f(tr)} | ${f(tat)} |');
    }
  } finally {
    root.deleteSync(recursive: true);
  }
}
