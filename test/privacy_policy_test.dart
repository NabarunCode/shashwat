// The privacy policy inside the app (Google Play User Data policy) opens
// from Settings in both views and every language, and its English text is
// the hosted page's text (store/privacy-policy.md), word for word.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/screens/privacy_screen.dart';
import 'package:shashwat/widgets/info_section.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final mode in ['simple', 'full']) {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('opens from Settings, reads to the end ($mode $lang)', (
        t,
      ) async {
        // Small phone with the biggest system text: the hardest fit.
        await startApp(
          t,
          Phone.small,
          readerPrefs(mode: mode, lang: lang, dark: true),
        );
        final l10n = lookupAppLocalizations(Locale(lang));
        await t.tap(find.byType(SettingsButton));
        await t.pumpAndSettle();
        final row = find.byKey(const ValueKey('privacy'));
        await t.scrollUntilVisible(row, 200);
        await t.ensureVisible(row);
        await t.pumpAndSettle();
        await t.tap(row);
        await t.pumpAndSettle();
        expect(find.byType(PrivacyScreen), findsOneWidget);
        await t.scrollUntilVisible(
          find.text(l10n.privacyContactBody),
          300,
          scrollable: find
              .descendant(
                of: find.byType(PrivacyScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('the email is a link on both pages ($lang)', (t) async {
      final opened = <Uri>[];
      final original = openInfoLink;
      addTearDown(() => openInfoLink = original);
      var hasMailApp = true;
      openInfoLink = (uri) async {
        opened.add(uri);
        return hasMailApp;
      };
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await startApp(
        t,
        const Phone('tall', Size(411, 4000), 1.0),
        readerPrefs(mode: 'simple', lang: lang, dark: false),
      );
      final l10n = lookupAppLocalizations(Locale(lang));
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      for (final page in ['about-texts', 'privacy']) {
        await t.tap(find.byKey(ValueKey(page)));
        await t.pumpAndSettle();
        opened.clear();
        await t.tapOnText(find.textRange.ofSubstring(appEmail));
        await t.pumpAndSettle();
        expect(opened, [Uri.parse('mailto:$appEmail')]);
        expect(copied, isNull);
        if (page == 'privacy') {
          await t.tapOnText(find.textRange.ofSubstring('findahelpline.com'));
          expect(opened.last, Uri.parse('https://findahelpline.com'));
          // No mail app: the address is copied and the reader is told.
          hasMailApp = false;
          await t.tapOnText(find.textRange.ofSubstring(appEmail));
          await t.pump();
          await t.pump(const Duration(milliseconds: 500));
          expect(copied, appEmail);
          expect(find.text(l10n.addressCopied), findsOneWidget);
        } else {
          await t.tap(find.byType(BackButton));
          await t.pumpAndSettle();
        }
      }
    });
  }

  testWidgets('the English text matches the hosted page', (t) async {
    await startApp(
      t,
      const Phone('tall', Size(411, 4000), 1.0),
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await t.tap(find.byType(SettingsButton));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('privacy')));
    await t.pumpAndSettle();
    final shown = [
      for (final s in t.widgetList<InfoSection>(find.byType(InfoSection)))
        '${s.title}\n\n${s.body}',
    ].join('\n\n');
    final page = File('store/privacy-policy.md')
        .readAsStringSync()
        .replaceFirst('# Privacy policy\n\n', '')
        .replaceAll('## ', '')
        .trim();
    expect(shown, page);
  });
}
