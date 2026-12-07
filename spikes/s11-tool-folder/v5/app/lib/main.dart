import 'package:flutter/material.dart';
import 'package:tool_hanoi_ui/view.dart' deferred as hanoi;
void main() => runApp(MaterialApp(home: FutureBuilder(future: hanoi.loadLibrary(), builder: (c, s) => s.connectionState == ConnectionState.done ? hanoi.HanoiView() : const SizedBox())));
