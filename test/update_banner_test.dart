import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/state/scope.dart';
import 'package:shashwat/update/update_banner.dart';

class FakeUpdates implements UpdateService {
  FakeUpdates({this.available = false, this.downloaded = false});
  bool available, downloaded, installed = false;
  final downloadDone = Completer<bool>();

  @override
  Future<bool> updateAvailable() async => available;
  @override
  Future<bool> updateDownloaded() async => downloaded;
  @override
  Future<bool> download() => downloadDone.future;
  @override
  Future<void> install() async => installed = true;
}

void main() {
  final library = VerseLibrary.parse(
    File('assets/data/verses.sample.json').readAsStringSync(),
    isSample: true,
  );

  Future<void> pump(WidgetTester tester, UpdateService? updates) async {
    SharedPreferences.setMockInitialValues({
      'mode': 'simple',
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
    });
    final state = AppState(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ShashwatApp(state: state, library: library, updates: updates),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no banner when there is no update', (tester) async {
    await pump(tester, FakeUpdates());
    expect(find.text('A new version of Shashwat is ready.'), findsNothing);
  });

  testWidgets('update: download in the background, then restart', (
    tester,
  ) async {
    final updates = FakeUpdates(available: true);
    await pump(tester, updates);
    expect(find.text('A new version of Shashwat is ready.'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pump();
    expect(find.text('Downloading the update. Keep reading.'), findsOneWidget);
    // Reading still works while it downloads.
    expect(find.byTooltip('Next'), findsOneWidget);
    updates.downloadDone.complete(true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    expect(updates.installed, isTrue);
  });

  testWidgets('Later hides the banner', (tester) async {
    await pump(tester, FakeUpdates(available: true));
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('A new version of Shashwat is ready.'), findsNothing);
  });

  testWidgets('Later stays after a light/dark flip (M13)', (tester) async {
    await pump(tester, FakeUpdates(available: true));
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    final state = AppScope.state(
      tester.element(find.byType(Scaffold).first),
    );
    state.themeChoice = ThemeChoice.light;
    await tester.pumpAndSettle();
    state.themeChoice = ThemeChoice.dark;
    await tester.pumpAndSettle();
    expect(find.text('A new version of Shashwat is ready.'), findsNothing);
  });
}
