import 'dart:convert';
import 'package:tool_hanoi/logic.dart';
void main() => print(jsonEncode({'hanoi': hanoiMoves(3)}));
