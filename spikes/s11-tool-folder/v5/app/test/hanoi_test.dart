import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tool_hanoi_ui/view.dart';
void main() {
  testWidgets('view', (t) async { await t.pumpWidget(const MaterialApp(home: HanoiView())); expect(find.text('moves: 7'), findsOneWidget); });
  testWidgets('asset', (t) async { expect((await rootBundle.loadString('packages/tool_hanoi_ui/assets/config.txt')).trim(), 'discs=3'); });
}

