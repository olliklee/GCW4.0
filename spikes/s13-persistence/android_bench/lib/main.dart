// S-13 Teil C: shared_preferences auf Android messen. Wegwerfcode.
// Phase 1 (Store leer): schreiben/messen. Phase 2 (Daten vorhanden): Kaltstart, Migration, Grenzen.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences/util/legacy_to_async_migration_util.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_android/shared_preferences_android.dart';

void r(String s) => debugPrint('RESULT|$s');

final String kb = 'x' * 900; // ca. 1 KiB JSON mit Umschlag
String rec(int i) => jsonEncode({'v': 1, 'data': {'i': i, 'p': kb}});

Future<T> timed<T>(String label, Future<T> Function() f) async {
  final sw = Stopwatch()..start();
  final v = await f();
  r('$label|${sw.elapsedMicroseconds / 1000} ms');
  return v;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final sw = Stopwatch()..start();
    final legacy = await SharedPreferences.getInstance();
    final first = sw.elapsedMicroseconds / 1000;
    final cold = legacy.containsKey('v1/hist/9999');
    r('phase|${cold ? 2 : 1}');
    r('legacy.getInstance (${cold ? "10000 Satz vorhanden" : "leer"})|$first ms');
    if (cold) {
      await phase2(legacy);
    } else {
      await phase1(legacy);
    }
  } catch (e, s) {
    r('FATAL|${e.runtimeType}: $e');
    debugPrint('$s');
  }
  r('done|');
  await Future<void>.delayed(const Duration(milliseconds: 500));
  exit(0);
}

Future<void> phase1(SharedPreferences p) async {
  // (1) legacy
  r('--- legacy ---|');
  final sw = Stopwatch()..start();
  for (var i = 0; i < 10000; i++) {
    await p.setString('v1/hist/$i', rec(i));
    if (i + 1 == 1000 || i + 1 == 10000) {
      final n = i + 1;
      final t = sw.elapsedMicroseconds / 1000;
      r('legacy write N=$n|total $t ms, per op ${(t / n).toStringAsFixed(3)} ms (kumuliert)');
      sw.stop();
      final rs = Stopwatch()..start();
      for (var k = 0; k < 3; k++) {
        await p.setString('v1/hist/idx', rec(k));
        await p.reload();
        var c = 0;
        for (final key in p.getKeys()) {
          if (key.startsWith('v1/hist/')) {
            c += p.getString(key)!.length;
          }
        }
      }
      r('legacy add+reloadAll N=$n|${rs.elapsedMicroseconds / 3000} ms (Mittel aus 3)');
      final ns = Stopwatch()..start();
      for (var k = 0; k < 20; k++) {
        await p.setString('v1/hist/idx', rec(k));
      }
      r('legacy add ohne reload N=$n|${ns.elapsedMicroseconds / 20000} ms (Mittel aus 20)');
      sw.start();
    }
  }
  // (2) neue APIs, andere Schluessel
  r('--- WithCache ---|');
  final wc = await timed('WithCache.create (Store: 10000 Altsaetze legacy)', () =>
      SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions()));
  final w = Stopwatch()..start();
  for (var i = 0; i < 10000; i++) {
    await wc.setString('v1/new/$i', rec(i));
    if (i + 1 == 1000 || i + 1 == 10000) {
      final n = i + 1;
      final t = w.elapsedMicroseconds / 1000;
      r('WithCache write N=$n|total $t ms, per op ${(t / n).toStringAsFixed(3)} ms (kumuliert)');
      w.stop();
      final rs = Stopwatch()..start();
      for (var k = 0; k < 3; k++) {
        await wc.setString('v1/new/idx', rec(k));
        await wc.reloadCache();
        var c = 0;
        for (final key in wc.keys) {
          if (key.startsWith('v1/new/')) c += wc.getString(key)!.length;
        }
      }
      r('WithCache add+reloadAll N=$n|${rs.elapsedMicroseconds / 3000} ms (Mittel aus 3)');
      w.start();
    }
  }
  r('--- Async (DataStore) ---|');
  final a = SharedPreferencesAsync();
  final s = Stopwatch()..start();
  for (var i = 0; i < 10000; i++) {
    await a.setString('v1/async/$i', rec(i));
    if (i + 1 == 1000 || i + 1 == 10000) {
      final n = i + 1;
      final t = s.elapsedMicroseconds / 1000;
      r('Async write N=$n|total $t ms, per op ${(t / n).toStringAsFixed(3)} ms (kumuliert)');
      s.stop();
      final rs = Stopwatch()..start();
      for (var k = 0; k < 3; k++) {
        await a.setString('v1/async/idx', rec(k));
        final keys = await a.getKeys();
        final all = await a.getAll(allowList: keys.where((e) => e.startsWith('v1/async/')).toSet());
        all.length;
      }
      r('Async add+getAll N=$n|${rs.elapsedMicroseconds / 3000} ms (Mittel aus 3)');
      final ps = Stopwatch()..start();
      final keys = await a.getKeys();
      var c = 0;
      for (final key in keys.where((e) => e.startsWith('v1/async/'))) {
        c += (await a.getString(key))!.length;
      }
      r('Async reload per Einzel-getString N=$n|${ps.elapsedMicroseconds / 1000} ms');
      s.start();
    }
  }
  // Praefix-Test
  r('--- Praefix ---|');
  await p.setString('probe/L', 'legacy');
  final ad = SharedPreferencesAsync();
  r('legacy set probe/L -> Async(DataStore) getString(probe/L)|${await ad.getString('probe/L')}');
  r('legacy set probe/L -> Async(DataStore) getString(flutter.probe/L)|${await ad.getString('flutter.probe/L')}');
  const sp = SharedPreferencesAsyncAndroidOptions(
      backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences);
  final asp = SharedPreferencesAsync(options: sp);
  r('legacy set probe/L -> Async(SP-Backend) getString(probe/L)|${await asp.getString('probe/L')}');
  r('legacy set probe/L -> Async(SP-Backend) getString(flutter.probe/L)|${await asp.getString('flutter.probe/L')}');
  await asp.setString('probe/A', 'async-sp');
  await p.reload();
  r('Async(SP-Backend) set probe/A -> legacy getString(probe/A)|${p.getString('probe/A')}');
  r('Async(SP-Backend) set probe/A -> legacy getString(flutter.probe/A)|${p.getString('flutter.probe/A')}');
  await ad.setString('probe/D', 'async-ds');
  await p.reload();
  r('Async(DataStore) set probe/D -> legacy getString(probe/D)|${p.getString('probe/D')}');
}

Future<void> phase2(SharedPreferences p) async {
  r('legacy Keys|${p.getKeys().length}');
  final wc = await timed('WithCache.create (10000 Satz DataStore)', () =>
      SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions()));
  r('WithCache keys|${wc.keys.length}');
  final a = SharedPreferencesAsync();
  await timed('Async getAll (v1/async/, 10000 Satz, erster Zugriff)', () async {
    final keys = await a.getKeys();
    final all = await a.getAll(allowList: keys.where((e) => e.startsWith('v1/async/')).toSet());
    r('Async getAll count|${all.length}');
  });
  // Migration legacy -> Async (SP-Backend schreibt dieselbe Datei; DataStore anderes Ziel)
  r('--- Migration ---|');
  try {
    await timed('migrateLegacy...->Async(DataStore)', () async {
      await migrateLegacySharedPreferencesToSharedPreferencesAsyncIfNecessary(
        legacySharedPreferencesInstance: p,
        sharedPreferencesAsyncOptions: const SharedPreferencesOptions(),
        migrationCompletedKey: 'migrationCompleted',
      );
    });
    final ad = SharedPreferencesAsync();
    r('nach Migration: Async getString(v1/hist/5) length|${(await ad.getString('v1/hist/5'))?.length}');
    r('nach Migration: Async getString(flutter.v1/hist/5) length|${(await ad.getString('flutter.v1/hist/5'))?.length}');
  } catch (e) {
    r('Migration FEHLER|${e.runtimeType}: $e');
  }
  // (4) Grenzen
  r('--- Grenzen ---|');
  var ok = true;
  for (final mb in [5, 50]) {
    if (!ok) {
      r('legacy $mb MB|uebersprungen (vorheriger Fehler)');
      continue;
    }
    try {
      final big = 'y' * (mb * 1024 * 1024);
      final sw = Stopwatch()..start();
      final res = await p.setString('big/$mb', big);
      r('legacy setString $mb MB|${sw.elapsedMicroseconds / 1000} ms, result=$res');
      final rl = Stopwatch()..start();
      await p.reload();
      r('legacy reload nach $mb MB|${rl.elapsedMicroseconds / 1000} ms, len=${p.getString('big/$mb')?.length}');
    } catch (e) {
      ok = false;
      r('legacy $mb MB FEHLER|${e.runtimeType}: ${e.toString().split('\n').first}');
    }
  }
}
