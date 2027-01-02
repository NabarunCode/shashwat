// The home screen widget's file (D122), assets/data/widget_daily.json: the
// daily list with its words and pictures, made from the app's own data so the
// widget, which runs without the app, always shows the app's verse of the day.
//
// After a change to the daily list, a translation or a picture:
//   WIDGET_DATA=1 flutter test test/home_widget_data_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/data/daily_verses.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/picture_crops.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/widgets/picture_card.dart';

void main() {
  final file = File('assets/data/widget_daily.json');
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());

  String digits(String s, String lang) => lang != 'bn'
      ? s
      : s.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)],
        );

  List<String> words(List<Verse> group, String lang) {
    final l10n = lookupAppLocalizations(Locale(lang));
    final first = digits(group.first.id, lang);
    final number = group.length == 1
        ? first
        : l10n.verseRange(first, digits(group.last.id, lang));
    return [
      '${l10n.navToday} · $number',
      [for (final v in group) v.translations[lang]!['plain']!].join(' '),
    ];
  }

  test('the widget has the same verses, words and pictures as the app', () {
    final items = [
      for (final id in dailyVerseIds)
        () {
          final v = library.byId(id)!;
          final group = library.groupOf(v);
          final picture = PictureCard.assetFor(id)!;
          expect(File(picture).existsSync(), isTrue, reason: picture);
          final crop = pictureCrop(picture);
          return {
            'id': id,
            'picture': picture,
            if (crop != 0) 'crop': crop,
            for (final lang in ['en', 'hi', 'bn']) lang: words(group, lang),
          };
        }(),
    ];
    final start = VerseLibrary.gitaJayanti2026;
    final text =
        '{"start": "${start.toIso8601String().substring(0, 10)}", "items": [\n'
        '${items.map(jsonEncode).join(',\n')}\n]}\n';
    if (Platform.environment['WIDGET_DATA'] == '1') {
      file.writeAsStringSync(text);
    }
    expect(
      file.existsSync() ? file.readAsStringSync() : '',
      text,
      reason: 'Run: WIDGET_DATA=1 flutter test test/home_widget_data_test.dart',
    );
  });
}
