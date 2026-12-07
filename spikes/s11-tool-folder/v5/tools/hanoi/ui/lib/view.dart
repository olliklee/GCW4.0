import 'package:flutter/material.dart';
import 'package:tool_hanoi/logic.dart';
class HanoiView extends StatelessWidget {
  const HanoiView({super.key});
  @override
  Widget build(BuildContext c) => Text('moves: ${hanoiMoves(3)}');
}
