import 'package:flutter/material.dart';
import 'generated/views.g.dart';
import '../../tools/echo/view.dart' deferred as echo;
Future<Widget> lazy() async { await echo.loadLibrary(); return echo.echoView('hi'); }
void main() => runApp(const MaterialApp(home: Scaffold(body: HanoiView())));
