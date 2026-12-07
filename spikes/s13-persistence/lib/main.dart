import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;
import 'common.dart';

Future<void> post(String line) async {
  // ignore: avoid_print
  print(line);
  await Future<void>.delayed(Duration.zero);
}

String f(Duration d) => (d.inMicroseconds / 1000).toStringAsFixed(1);

/// Wie PrefsKeyValueStore des Prototyps (SharedPreferences.getInstance).
final class PrefsKv implements KeyValueStore {
  SharedPreferences? _p;
  Future<SharedPreferences> get p async => _p ??= await SharedPreferences.getInstance();
  @override
  Future<String?> readString(String k) async => (await p).getString(k);
  @override
  Future<void> writeString(String k, String v) async {
    if (!await (await p).setString(k, v)) throw StateError('setString=false');
  }
  @override
  Future<List<String>?> readStringList(String k) async => (await p).getStringList(k);
  @override
  Future<void> writeStringList(String k, List<String> v) async {
    if (!await (await p).setStringList(k, v)) throw StateError('setStringList=false');
  }
  @override
  Future<void> remove(String k) async => (await p).remove(k);
  @override
  Future<Set<String>> keys() async => (await p).getKeys();
}

// ---------- IndexedDB (package:web) ----------
Future<T> req<T extends JSAny?>(web.IDBRequest r) {
  final c = Completer<T>();
  r.onsuccess = ((web.Event _) => c.complete(r.result as T)).toJS;
  r.onerror = ((web.Event _) => c.completeError('idb error: ${r.error?.name}')).toJS;
  return c.future;
}

Future<void> txDone(web.IDBTransaction t) {
  final c = Completer<void>();
  t.oncomplete = ((web.Event _) => c.complete()).toJS;
  t.onerror = ((web.Event _) => c.completeError('tx error: ${t.error?.name}')).toJS;
  t.onabort = ((web.Event _) => c.completeError('tx abort: ${t.error?.name}')).toJS;
  return c.future;
}

Future<web.IDBDatabase> openDb(String name) async {
  await req(web.window.indexedDB.deleteDatabase(name));
  final r = web.window.indexedDB.open(name, 1);
  r.onupgradeneeded = ((web.Event _) {
    (r.result as web.IDBDatabase).createObjectStore('r');
  }).toJS;
  return req<web.IDBDatabase>(r);
}

/// KeyValueStore ueber IndexedDB: alles asynchron, ein Objektspeicher 'r'.
final class IdbKv implements KeyValueStore {
  IdbKv(this.db);
  final web.IDBDatabase db;
  web.IDBObjectStore _s(String mode) =>
      db.transaction('r'.toJS, mode).objectStore('r');
  @override
  Future<String?> readString(String k) async =>
      (await req<JSAny?>(_s('readonly').get(k.toJS)) as JSString?)?.toDart;
  @override
  Future<void> writeString(String k, String v) async {
    final t = db.transaction('r'.toJS, 'readwrite');
    t.objectStore('r').put(v.toJS, k.toJS);
    await txDone(t);
  }
  @override
  Future<List<String>?> readStringList(String k) async {
    final s = await readString(k);
    return s == null ? null : (jsonDecode(s) as List).cast<String>();
  }
  @override
  Future<void> writeStringList(String k, List<String> v) => writeString(k, jsonEncode(v));
  @override
  Future<void> remove(String k) async {
    final t = db.transaction('r'.toJS, 'readwrite');
    t.objectStore('r').delete(k.toJS);
    await txDone(t);
  }
  @override
  Future<Set<String>> keys() async {
    final a = await req<JSArray>(_s('readonly').getAllKeys());
    return a.toDart.map((e) => (e as JSString).toDart).toSet();
  }
  /// Stapelschreiben in EINER Transaktion (nicht Teil des Interfaces).
  Future<void> putMany(Map<String, String> m) async {
    final t = db.transaction('r'.toJS, 'readwrite');
    final s = t.objectStore('r');
    m.forEach((k, v) => s.put(v.toJS, k.toJS));
    await txDone(t);
  }
  /// Alle Datensaetze mit einem Aufruf (statt N Einzelzugriffen).
  Future<int> loadAllBulk() async {
    final a = await req<JSArray>(_s('readonly').getAll());
    var c = 0;
    for (final e in a.toDart) {
      if (jsonDecode((e as JSString).toDart) is Map) c++;
    }
    return c;
  }
}

Future<String> estimate() async {
  final e = await web.window.navigator.storage.estimate().toDart;
  return 'usage=${e.usage} quota=${e.quota}';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await run();
  } catch (e, s) {
    await post('FATAL $e\n$s');
  }
  await post('DONE');
}

Future<void> run() async {
  final ls = web.window.localStorage;
  ls.clear();
  await post('## env\nuserAgent=${web.window.navigator.userAgent}\nestimate(start)=${await estimate()}');

  // 1) roh: localStorage bis zum Fehler (1 KB je Schluessel, ASCII)
  var n = 0;
  Object? err;
  final chunk = 'x' * 1024;
  try {
    while (n < 100000) { ls.setItem('raw/$n', chunk); n++; }
  } catch (e) { err = e; }
  var chars = 0;
  for (var i = 0; i < ls.length; i++) {
    chars += ls.key(i)!.length + ls.getItem(ls.key(i)!)!.length;
  }
  await post('## raw localStorage\nSaetze a 1 KiB bis Fehler=$n, Zeichen(key+value)=$chars\nFehler: runtimeType=${err.runtimeType} toString=$err');
  ls.clear();

  // 2) Prototyp-Muster ueber SharedPreferences (legacy getInstance)
  final kv = PrefsKv();
  final h = HistoryLike(kv);
  await post('## prototyp-muster (SharedPreferences.getInstance) ms je add, Mittel aus 5');
  await post('| N | add mit reload | add ohne reload | load alle | Zeichen in localStorage |');
  var have = 0;
  for (final target in [100, 500, 1000, 2000, 3000]) {
    try {
      for (var i = have; i < target; i++) { await kv.writeString(h.key('e$i'), makeRecord(i)); }
      have = target;
      await kv.writeStringList(HistoryLike.index, [for (var i = have - 1; i >= 0; i--) 'e$i']);
      final tl = Stopwatch()..start(); await h.load(); tl.stop();
      final sw = Stopwatch()..start();
      for (var k = 0; k < 5; k++) { await h.add(have + k); }
      final a = sw.elapsed; have += 5;
      sw..reset()..start();
      for (var k = 0; k < 5; k++) { await h.add(have + k, reload: false); }
      final b = sw.elapsed; have += 5;
      var c = 0;
      for (var i = 0; i < ls.length; i++) { c += ls.key(i)!.length + ls.getItem(ls.key(i)!)!.length; }
      await post('| $target | ${f(a ~/ 5)} | ${f(b ~/ 5)} | ${f(tl.elapsed)} | $c |');
    } catch (e) {
      await post('Fehler bei Ziel $target (have=$have): runtimeType=${e.runtimeType} msg=$e');
      break;
    }
  }
  // bis zum Fehler weiterschreiben ueber den Prototyp-Pfad
  Object? qerr;
  String cacheSees = '', rawSees = '';
  var i = have;
  try {
    for (; i < 100000; i++) { await kv.writeString(h.key('e$i'), makeRecord(i)); }
  } catch (e) {
    qerr = e;
    final k = h.key('e$i');
    cacheSees = ((await kv.readString(k)) != null).toString();
    rawSees = (ls.getItem('flutter.$k') != null).toString();
  }
  await post('## Quota ueber Prototyp-Pfad\nerster Fehler bei Satz $i (Saetze a ~1 KiB)\nFehler: runtimeType=${qerr.runtimeType} toString=$qerr\nnach Fehler: SharedPreferences-Cache liefert Wert=$cacheSees, localStorage enthaelt Wert=$rawSees');
  // Startkosten: getInstance mit voller localStorage (liest alles)
  final sw0 = Stopwatch()..start();
  var tot = 0;
  for (var j = 0; j < ls.length; j++) { tot += ls.getItem(ls.key(j)!)!.length; }
  await post('lesen aller localStorage-Werte (Startkosten Legacy-API, Naeherung): ${f(sw0.elapsed)} ms fuer $tot Zeichen');
  await post('estimate(nach localStorage)=${await estimate()}');
  ls.clear();

  // 3) IndexedDB
  await post('## IndexedDB (package:web), ms');
  await post('| N | N schreiben (1 Tx) | N Einzel-Tx (200) je | add mit reload (Einzelzugriffe, je) | add mit reload (getAll, je) | add ohne reload (je) | estimate |');
  for (final total in [1000, 10000, 50000]) {
    try {
      final idb = IdbKv(await openDb('s13_$total'));
      final hi = HistoryLike(idb);
      final recs = {for (var i = 0; i < total; i++) 'v1/history/e$i': makeRecord(i)};
      final sw = Stopwatch()..start();
      await idb.putMany(recs);
      await idb.writeStringList(HistoryLike.index, [for (var i = total - 1; i >= 0; i--) 'e$i']);
      final tw = sw.elapsed;
      sw..reset()..start();
      for (var k = 0; k < 200; k++) { await idb.writeString('v1/history/x$k', makeRecord(k)); }
      final tsingle = sw.elapsed ~/ 200;
      final reps = total >= 50000 ? 1 : 3;
      sw..reset()..start();
      for (var k = 0; k < reps; k++) { await hi.add(total + k); }
      final ta = sw.elapsed ~/ reps;
      sw..reset()..start();
      for (var k = 0; k < reps; k++) {
        await idb.writeString('v1/history/e${total + 100 + k}', makeRecord(total + 100 + k));
        final prev = await idb.readStringList(HistoryLike.index) ?? const [];
        await idb.writeStringList(HistoryLike.index, ['e${total + 100 + k}', ...prev]);
        await idb.loadAllBulk();
      }
      final tb = sw.elapsed ~/ reps;
      sw..reset()..start();
      for (var k = 0; k < reps; k++) { await hi.add(total + 200 + k, reload: false); }
      final tc = sw.elapsed ~/ reps;
      await post('| $total | ${f(tw)} | ${f(tsingle)} | ${f(ta)} | ${f(tb)} | ${f(tc)} | ${await estimate()} |');
      idb.db.close();
      await req(web.window.indexedDB.deleteDatabase('s13_$total'));
    } catch (e, s) {
      await post('IDB Fehler bei N=$total: ${e.runtimeType} $e\n$s');
    }
  }
}

