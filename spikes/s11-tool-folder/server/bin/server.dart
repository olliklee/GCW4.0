import 'dart:convert';
import 'package:core/core.dart';
void main() => print(jsonEncode({'rot13': rot13('Hello'), 'echo': echo('x'), 'hanoi': hanoiMoves(3)}));
