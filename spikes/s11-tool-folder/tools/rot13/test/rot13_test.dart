import 'package:test/test.dart';
import '../logic.dart';
void main() => test('rot13', () => expect(rot13('Abc'), 'Nop'));
