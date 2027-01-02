// Runs before every test file.
import 'dart:async';

import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/home_widget/home_widget.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // The tests run on a fixed clock (13 Dec 2026); the daily list starts on
  // 7 Dec there, the first launch the harness saves, as it did when it
  // counted from the first launch, so
  // screens and goldens show the same verse. The real start (20 Dec 2026,
  // D75) is checked in verse_of_the_day_test.dart.
  VerseLibrary.dailyStart = DateTime.utc(2026, 12, 7);
  // Most phones can add the home screen widget (D122), so Settings shows its
  // row in every test.
  HomeWidget.status.value = (canAdd: true, count: 0);
  await testMain();
}
