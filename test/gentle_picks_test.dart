// D88: where the app chooses a verse for the reader (Feelings, the daily
// verse and so the reminder), it never chooses one that shames, threatens,
// dismisses grief or urges a fight when read on its own. The full text and
// both reading paths keep every verse.
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/daily_verses.dart';
import 'package:shashwat/screens/feelings_screen.dart';

import 'support/ui_harness.dart';

/// Not for the daily verse, the reminder or any feeling.
const neverPicked = {
  '2.2', '2.3', '2.11', '2.18', '2.19', '2.26', '2.27', '2.28', '2.30', //
  '2.31', '2.33', '2.34', '2.35', '2.36', '2.37', '2.38', '2.49', '3.12',
  '3.16', '3.30', '3.32', '3.35', '4.13', '4.31', '4.40', '5.18', '7.15',
  '8.5', '8.6', '9.3', '9.11', '9.12', '11.32', '11.33', '11.34', '16.16',
  '16.19', '16.20', '16.21', '16.23', '17.28', '18.17', '18.41', '18.44',
  '18.48', '18.58', '18.59', '18.60',
};

/// Fine as a daily verse, but not beside this feeling.
const notForFeeling = {
  'grieving': {'2.13'},
  'angry': {'2.62'},
  'lost': {'6.6'},
  'hurt': {'2.14', '6.9'},
  'tired': {'6.5'},
};

void main() {
  test('no picked verse is on the never-picked list', () {
    final picked = {...dailyVerseIds, for (final f in feelings) ...f.verseIds};
    final shown = {
      for (final id in picked)
        for (final v in realLibrary.groupOf(realLibrary.byId(id)!)) v.id,
    };
    expect(shown.intersection(neverPicked), isEmpty);
  });

  test('each feeling has three different, fitting verses that exist', () {
    for (final f in feelings) {
      expect(f.verseIds.toSet().length, 3, reason: f.key);
      for (final id in f.verseIds) {
        expect(realLibrary.byId(id), isNotNull, reason: id);
      }
      expect(
        f.verseIds.toSet().intersection(notForFeeling[f.key] ?? const {}),
        isEmpty,
        reason: f.key,
      );
    }
  });
}
