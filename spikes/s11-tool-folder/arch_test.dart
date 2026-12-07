// Architekturtest-Prototyp: logic.dart darf kein Flutter importieren, server/ kein view.dart.
import 'dart:io';

final _import = RegExp(r'''^\s*(?:import|export)\s+['\"]([^'\"]+)['\"]''', multiLine: true);

Iterable<String> importsOf(File f) => _import.allMatches(f.readAsStringSync()).map((m) => m[1]!);

void main(List<String> args) {
  final root = Directory(args.isEmpty ? '.' : args.first);
  final errors = <String>[];
  for (final f in root.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('.dart_tool'))) {
    final p = f.path.replaceAll('\\', '/');
    for (final i in importsOf(f)) {
      if (p.endsWith('/logic.dart') && (i.startsWith('package:flutter') || i.startsWith('dart:ui'))) errors.add('$p -> $i (Logik importiert Flutter)');
      if (p.contains('/server/') && i.contains('view.dart')) errors.add('$p -> $i (Server importiert View)');
    }
  }
  errors.forEach(print);
  print(errors.isEmpty ? 'ARCH OK' : 'ARCH FAIL: ${errors.length}');
  exitCode = errors.isEmpty ? 0 : 1;
}
