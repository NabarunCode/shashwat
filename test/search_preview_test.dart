// Draft pictures for the search proposal; not part of the suite.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ui_harness.dart';

const his = Phone('his', Size(393, 800), 1.3);
const tag = String.fromEnvironment('TAG', defaultValue: 'after');

Future<void> snap(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  final ro = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('test/search_preview/$name-$tag.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> search(WidgetTester t, String q) async {
  final f = find.byKey(const ValueKey('verse-search'));
  if (f.evaluate().isEmpty) return;
  await t.enterText(f, q);
  await t.pump();
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  testWidgets('1 simple chapters en', (t) async {
    await startApp(t, his, readerPrefs(mode: 'simple', lang: 'en', dark: false), pixelRatio: 2);
    final b = find.byKey(const ValueKey('simple-chapters'));
    await t.ensureVisible(b);
    await t.tap(b);
    await snap(t, '1-simple-chapters-en');
  });
  testWidgets('2 full read bn', (t) async {
    await startApp(t, his, readerPrefs(mode: 'full', lang: 'bn', dark: true), pixelRatio: 2);
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await search(t, 'রাগ');
    await snap(t, '2-full-read-bn-anger');
  });
  testWidgets('3 full read en number', (t) async {
    await startApp(t, his, readerPrefs(mode: 'full', lang: 'en', dark: false), pixelRatio: 2);
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await search(t, 'anger');
    await snap(t, '3-full-read-en-anger');
  });
  testWidgets('4 hi number', (t) async {
    await startApp(t, his, readerPrefs(mode: 'simple', lang: 'hi', dark: false), pixelRatio: 2);
    final b = find.byKey(const ValueKey('simple-chapters'));
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    await search(t, '2.47');
    await snap(t, '4-simple-hi-number');
  });
}
