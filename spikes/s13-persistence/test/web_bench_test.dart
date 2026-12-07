@TestOn('browser')
library;
import 'package:flutter_test/flutter_test.dart';
import 'package:s13_persistence/main.dart' as m;

void main() {
  test('web bench', () async {
    await m.run();
  }, timeout: const Timeout(Duration(minutes: 20)));
}

