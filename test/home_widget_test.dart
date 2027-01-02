// The app's side of the home screen widget (D120): a tap opens its verse, a
// new language or theme reaches it, and Settings offers it only where the
// phone can add it. The widget itself is checked on real phones' Android by
// tools/widget_test.sh.
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/home_widget/home_widget.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/ui_harness.dart';

void main() {
  const channel = MethodChannel('in.shashwat.gita/device');
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());
  final calls = <MethodCall>[];
  Map<String, Object?> phone = {};

  setUpAll(loadAppFonts);
  setUp(() {
    calls.clear();
    phone = {'verse': null, 'canAdd': true, 'count': 0};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (c) async {
          calls.add(c);
          return c.method == 'widgetFront' ? phone : null;
        });
  });
  tearDown(() => HomeWidget.status.value = (canAdd: true, count: 0));

  Future<(AppState, HomeWidget)> make() async {
    SharedPreferences.setMockInitialValues({
      'first_launch': '2026-12-01',
      'mode': 'full',
      'language': 'en',
    });
    final state = AppState(await SharedPreferences.getInstance());
    final widget = HomeWidget(state: state, library: library);
    addTearDown(widget.dispose);
    return (state, widget);
  }

  test('a tap on the widget opens its verse, once', () async {
    final (state, widget) = await make();
    await widget.front();
    expect(state.reminderTaps, 0);
    phone = {...phone, 'verse': '2.47', 'count': 1};
    await widget.front();
    expect(state.reminderVerse, '2.47');
    expect(state.reminderTaps, 1);
    phone = {...phone, 'verse': '99.1'};
    await widget.front();
    expect(state.reminderTaps, 1, reason: 'an unknown verse opens nothing');
  });

  test(
    'a new language or theme reaches the widget, nothing else does',
    () async {
      final (state, widget) = await make();
      state.language = ContentLanguage.bn;
      await pumpEventQueue();
      expect(calls, isEmpty, reason: 'no widget on the home screen: no work');

      phone = {...phone, 'count': 1};
      await widget.front();
      calls.clear();
      state.language = ContentLanguage.hi;
      state.themeChoice = ThemeChoice.light;
      state.lastVerseId = '2.48';
      await pumpEventQueue();
      expect(calls.map((c) => c.method), ['widgetRefresh', 'widgetRefresh']);
      expect(calls.last.arguments, {'language': 'hi', 'theme': 'light'});
    },
  );

  for (final lang in ['en', 'hi', 'bn']) {
    for (final (size, scale) in [
      (const Size(411, 2400), 1.0),
      (const Size(320, 2800), 2.0),
    ]) {
      testWidgets('Settings offers the widget ($lang, ${scale}x)', (t) async {
        final semantics = t.ensureSemantics();
        final l10n = lookupAppLocalizations(Locale(lang));
        await startApp(
          t,
          Phone('w', size, scale),
          readerPrefs(mode: 'simple', lang: lang, dark: false),
        );
        await t.tap(find.byType(SettingsButton));
        await t.pumpAndSettle();
        final row = find.byKey(const ValueKey('home-widget'));
        final add = find.byKey(const ValueKey('home-widget-add'));
        expect(t.getSize(add).height, greaterThanOrEqualTo(48));
        // One stop for a screen reader, and it can be pressed (D116).
        final node = t.getSemantics(row).getSemanticsData();
        expect(node.label, contains(l10n.homeWidgetTitle));
        expect(node.label, contains(l10n.homeWidgetAdd));
        expect(node.hasAction(SemanticsAction.tap), isTrue);
        calls.clear();
        await t.tap(add);
        await t.pump();
        expect(calls.single.method, 'widgetAdd');

        HomeWidget.status.value = (canAdd: true, count: 1);
        await t.pumpAndSettle();
        expect(add, findsNothing);
        expect(find.text(l10n.homeWidgetAdded), findsOneWidget);

        HomeWidget.status.value = (canAdd: false, count: 0);
        await t.pumpAndSettle();
        expect(row, findsNothing);
        expect(t.takeException(), isNull);
        semantics.dispose();
      });
    }
  }
}
