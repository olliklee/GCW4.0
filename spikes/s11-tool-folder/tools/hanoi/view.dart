import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'logic.dart';

class HanoiView extends StatelessWidget {
  const HanoiView({super.key, this.n = 3});
  final int n;
  @override
  Widget build(BuildContext c) => Text('moves: ${hanoiMoves(n)}');
}
Future<String> loadCfg() => rootBundle.loadString('../tools/hanoi/assets/config.txt');
