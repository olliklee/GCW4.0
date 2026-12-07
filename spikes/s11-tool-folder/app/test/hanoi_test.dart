import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/generated/views.g.dart';
import 'package:flutter/material.dart';
void main() {
  testWidgets('hanoi', (t) async {
    await t.pumpWidget(const MaterialApp(home: HanoiView(n: 4)));
    expect(find.text('moves: 15'), findsOneWidget);
  });
  testWidgets('asset', (t) async {
    final s = await rootBundle.loadString('../tools/hanoi/assets/config.txt');
    expect(s, 'discs=3');
  });
}
