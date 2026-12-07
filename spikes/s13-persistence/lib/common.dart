import 'dart:convert';

abstract interface class KeyValueStore {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<List<String>?> readStringList(String key);
  Future<void> writeStringList(String key, List<String> value);
  Future<void> remove(String key);
  Future<Set<String>> keys();
}

final class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _v = {};
  @override
  Future<String?> readString(String key) async => _v[key] as String?;
  @override
  Future<void> writeString(String key, String value) async => _v[key] = value;
  @override
  Future<List<String>?> readStringList(String key) async =>
      (_v[key] as List<String>?)?.toList();
  @override
  Future<void> writeStringList(String key, List<String> value) async =>
      _v[key] = List<String>.from(value);
  @override
  Future<void> remove(String key) async => _v.remove(key);
  @override
  Future<Set<String>> keys() async => _v.keys.toSet();
}

/// Verlaufssatz (Umschlag {v,data}) mit genau [size] Zeichen (ASCII = Bytes).
String makeRecord(int i, {int size = 1024}) {
  String build(String payload) => jsonEncode({
        'v': 1,
        'data': {
          'id': 'e$i',
          'toolId': 'rot13',
          'at': '2026-12-02T10:00:00.000',
          'summary': 'ROT-13 $i',
          'values': {'input': payload},
        },
      });
  final base = build('').length;
  final n = size - base;
  final payload = String.fromCharCodes(
      List.generate(n, (k) => 97 + (k * 7 + i) % 26));
  return build(payload);
}

/// Nachbau von HistoryStore.add/load des Prototyps (Muster: Datensatz je
/// Schluessel + Index; add liest danach alle Datensaetze neu).
final class HistoryLike {
  HistoryLike(this.store);
  final KeyValueStore store;
  static const index = 'v1/history/index';
  String key(String id) => 'v1/history/$id';

  Future<int> load() async {
    final ids = await store.readStringList(index) ?? const [];
    var count = 0;
    for (final id in ids) {
      final raw = await store.readString(key(id));
      if (raw == null) continue;
      final d = jsonDecode(raw);
      if (d case {'v': 1, 'data': final Map<String, Object?> data}) {
        if (data['id'] is String) count++;
      }
    }
    return count;
  }

  Future<int> add(int i, {bool reload = true}) async {
    await store.writeString(key('e$i'), makeRecord(i));
    final prev = await store.readStringList(index) ?? const [];
    await store.writeStringList(index, ['e$i', ...prev.where((x) => x != 'e$i')]);
    return reload ? load() : 0;
  }

  /// Schnell fuellen (ohne Reload), Index einmal am Ende.
  Future<void> prefill(int n) async {
    for (var i = 0; i < n; i++) {
      await store.writeString(key('e$i'), makeRecord(i));
    }
    await store.writeStringList(index, [for (var i = n - 1; i >= 0; i--) 'e$i']);
  }
}
