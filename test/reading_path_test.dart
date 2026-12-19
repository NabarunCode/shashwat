import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/chapter_wheel.dart';

import 'support/ui_harness.dart';

void main() {
  test(
    'a new install starts on the Wisdom path; older ones keep full (D45)',
    () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = AppState(await SharedPreferences.getInstance());
      expect(fresh.readingPath, ReadingPath.wisdom);
      SharedPreferences.setMockInitialValues({'first_launch': '2026-12-08'});
      final older = AppState(await SharedPreferences.getInstance());
      expect(older.readingPath, ReadingPath.full);
    },
  );

  testWidgets('the chapter wheel follows the Wisdom path (D45)', (t) async {
    final wisdomCh1 = realLibrary
        .inChapter(1, wisdomOnly: true)
        .map((v) => v.id)
        .toList();
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
      'reading_path': 'wisdom',
      'read_verses': wisdomCh1,
    });
    await t.scrollUntilVisible(
      find.byType(ChapterWheel),
      200,
      // The page's own scroll; the pages themselves swipe sideways.
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    final wheel = t.widget<ChapterWheel>(find.byType(ChapterWheel));
    expect(wheel.finished, contains(1));
    expect(wheel.progress[1], 1.0);
  });
}
