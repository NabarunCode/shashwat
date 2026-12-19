// The phone's Back never closes the app from a screen other than the home
// screen, in either view (D87, 19 Dec 2026: Back from Full view's Read tab,
// the chapter list, closed the app). Android asks the app first only when
// the app has said it handles Back (SystemNavigator.setFrameworkHandlesBack),
// so this test listens for that, the way the phone does.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/simple_home.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  /// What the app last told Android: true when it handles Back itself.
  bool? handlesBack;

  Future<void> start(WidgetTester t, String mode) async {
    handlesBack = null;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handlesBack = call.arguments as bool;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: mode, lang: 'en', dark: true),
      'last_verse': '1.32',
    });
  }

  Future<void> phoneBack(WidgetTester t) async {
    expect(handlesBack, isTrue, reason: 'Android would close the app here');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
  }

  for (final tab in ['Read', 'Feelings']) {
    testWidgets('Full: Back on the $tab tab goes to Daily verse', (t) async {
      await start(t, 'full');
      expect(handlesBack, isFalse, reason: 'home: Back leaves the app');
      await t.tap(find.text(tab).last);
      await t.pumpAndSettle();
      await phoneBack(t);
      expect(find.byType(TodayTab).hitTestable(), findsOneWidget);
      expect(handlesBack, isFalse, reason: 'home again: Back leaves');
    });
  }

  testWidgets('Full: Back from a chapter lands on Read, then Daily verse', (
    t,
  ) async {
    await start(t, 'full');
    await t.tap(find.text('Read').last);
    await t.pumpAndSettle();
    await t.tap(find.byType(ListTile).first);
    await t.pumpAndSettle();
    await phoneBack(t);
    expect(find.byType(ReadTab).hitTestable(), findsOneWidget);
    await phoneBack(t);
    expect(find.byType(TodayTab).hitTestable(), findsOneWidget);
  });

  testWidgets('Simple: Back from Chapters goes home', (t) async {
    await start(t, 'simple');
    expect(handlesBack, isFalse);
    await t.tap(find.byKey(const ValueKey('simple-chapters')));
    await t.pumpAndSettle();
    expect(find.byType(ReadTab), findsOneWidget);
    await phoneBack(t);
    expect(find.byType(ReadTab), findsNothing);
    expect(find.byType(SimpleHome).hitTestable(), findsOneWidget);
  });
}
