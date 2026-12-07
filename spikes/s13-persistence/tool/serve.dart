import 'dart:io';

/// Statischer Server fuer build/web + POST /r (Messergebnisse in web_results.md).
Future<void> main() async {
  final out = File('web_results.md')..writeAsStringSync('');
  final server = await HttpServer.bind('127.0.0.1', 8765);
  await for (final r in server) {
    if (r.method == 'POST') {
      final body = await r.fold<List<int>>([], (a, b) => a..addAll(b));
      out.writeAsStringSync('${String.fromCharCodes(body)}\n', mode: FileMode.append);
      r.response.statusCode = 200;
      await r.response.close();
      continue;
    }
    var p = r.uri.path == '/' ? '/index.html' : r.uri.path;
    final f = File('build/web$p');
    if (!f.existsSync()) { r.response.statusCode = 404; await r.response.close(); continue; }
    final ext = p.split('.').last;
    r.response.headers.contentType = switch (ext) {
      'html' => ContentType.html,
      'js' || 'mjs' => ContentType('text', 'javascript'),
      'wasm' => ContentType('application', 'wasm'),
      'json' => ContentType.json,
      _ => ContentType.binary,
    };
    await r.response.addStream(f.openRead());
    await r.response.close();
  }
}
