// Verse numbers in the chapter lists stay on one line (D114, 26 Dec 2026).
// In a column of fixed width the Bengali 18.66 broke in two one step above
// normal text ("১৮.৬" over "৬"), and at 1.5x every two-digit verse did.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/read_screen.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  // The widest numbers, and linked verses ("1.26" over "to 1.30").
  const ids = ['1.10', '1.26', '2.47', '8.28', '10.20', '13.34', '18.66'];

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('one line at every text size ($lang)', (t) async {
      for (final size in [1.0, 1.15, 1.3, 1.5, 1.8, 2.0]) {
        await startApp(
          t,
          Phone('list', const Size(360, 740), size),
          readerPrefs(mode: 'full', lang: lang, dark: false),
        );
        Navigator.of(t.element(find.byType(Scaffold).first)).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final id in ids)
                      VerseListTile(verse: realLibrary.byId(id)!, onTap: () {}),
                  ],
                ),
              ),
            ),
          ),
        );
        // A row too tall for its first column fails the test here.
        await t.pumpAndSettle();
        final rows = find.byType(VerseListTile);
        expect(rows, findsNWidgets(ids.length));
        final heights = <int>{};
        for (var i = 0; i < ids.length; i++) {
          final number = t.renderObject<RenderParagraph>(
            find
                .descendant(of: rows.at(i), matching: find.byType(RichText))
                .first,
          );
          final text = number.text.toPlainText();
          final lines = number
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: text.length),
              )
              .map((b) => b.top.round())
              .toSet();
          expect(lines, hasLength(1), reason: '$text at $size');
          // Whole on screen, and clear of the meaning beside it.
          final title = t.getRect(
            find
                .descendant(of: rows.at(i), matching: find.byType(RichText))
                .at(i == 1 ? 2 : 1),
          );
          final box = t.getRect(
            find
                .descendant(of: rows.at(i), matching: find.byType(RichText))
                .first,
          );
          heights.add(box.height.round());
          final column = t.getRect(
            find.descendant(of: rows.at(i), matching: find.byType(Column)),
          );
          final row = t.getRect(rows.at(i));
          expect(column.top, greaterThanOrEqualTo(row.top));
          expect(column.bottom, lessThanOrEqualTo(row.bottom));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThan(title.left), reason: '$text at $size');
        }
        // Linked verses are not smaller than their neighbours.
        expect(heights, hasLength(1), reason: 'at $size');
      }
    });
  }
}
