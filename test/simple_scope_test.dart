// D29 and D46 in Simple view: a passage or list opened from Simple keeps
// its own order, so on the Wisdom path a passage still shows every verse.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/state/scope.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Simple: the full passage walks every verse on the Wisdom path', (
    t,
  ) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: false),
      'reading_path': 'wisdom',
      'last_verse': '1.1',
    });
    final ctx = t.element(find.byType(Scaffold).first);
    final library = AppScope.library(ctx);
    expect(
      library.pathVerses(wisdomOnly: true).any((v) => v.id == '1.2'),
      isFalse,
    );
    TodayVerseCard.openPassage(ctx, library.byId('1.1')!);
    await t.pumpAndSettle();
    expect(state.lastVerseId, '1.1');
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    // 1.2 is not on the Wisdom path, but it is in the passage.
    expect(library.groupOf(library.byId(state.lastVerseId!)!).first.id, '1.2');
    await t.tap(find.byTooltip('Previous'));
    await t.pumpAndSettle();
    expect(state.lastVerseId, '1.1');
  });

  testWidgets('Simple: Favourites walk the starred verses in order', (t) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: false),
      'favourites': ['2.47', '6.5'],
    });
    await t.ensureVisible(find.byKey(const ValueKey('simple-chapters')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('simple-chapters')));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.star_rounded).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(ListTile).first);
    await t.pumpAndSettle();
    expect(state.lastVerseId, '2.47');
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    expect(state.lastVerseId, '6.5');
    // Back to today leaves the list: the reading path applies again.
    state.lastVerseId = null;
    await t.pumpAndSettle();
    expect(state.simpleScope, isNull);
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    expect(state.lastVerseId, isNot('2.47'));
  });
}
