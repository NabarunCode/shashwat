// Settings with a screen reader (D116, 26 Dec 2026). "Sanskrit reading",
// "Background volume" and "Download all audio" were one single button, so a
// tap on the heading started the download, and the volume bar said only
// "100%". Every control is its own stop and says its own name.
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/fake_audio.dart';
import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('each Settings control stands alone ($lang)', (t) async {
      final semantics = t.ensureSemantics();
      final tmp = Directory.systemTemp.createTempSync('reader');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final listen = (await t.runAsync(() async {
        final store = AudioStore(
          root: tmp,
          fetcher: MapFetcher(serverWithBed()),
        );
        await store.manifest(refresh: true);
        return ListenController(
          store: store,
          backend: SilentBackend(),
          chapterVerseIds: (_) => const [],
        );
      }))!;
      await startApp(
        t,
        const Phone('tall', Size(411, 2600), 1.0),
        readerPrefs(mode: 'full', lang: lang, dark: false),
        listen: listen,
      );
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      for (var i = 0; i < 30 && find.byType(Slider).evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await t.pump();
      }
      await t.pumpAndSettle();
      final l10n = lookupAppLocalizations(Locale(lang));

      final stops = <SemanticsData>[];
      final crowded = <String>[];
      // The words a screen reader says at each stop, and any control that
      // has another control inside it.
      int controls(SemanticsNode n) {
        final d = n.getSemanticsData();
        if (!n.isMergedIntoParent) stops.add(d);
        final acts =
            !n.isMergedIntoParent &&
            (d.hasAction(SemanticsAction.tap) ||
                d.hasAction(SemanticsAction.increase));
        var inside = 0;
        n.visitChildren((c) {
          inside += controls(c);
          return true;
        });
        if (acts && inside > 0) crowded.add(d.label);
        return inside + (acts ? 1 : 0);
      }

      controls(t.getSemantics(find.byType(Scaffold).last));
      expect(crowded, isEmpty);

      SemanticsData stop(String words) =>
          stops.singleWhere((d) => d.label.split('\n').contains(words));
      expect(
        stop(l10n.sanskritAudio).hasAction(SemanticsAction.tap),
        isFalse,
        reason: 'the heading is no button',
      );
      final download = stop(l10n.downloadAll);
      expect(download.hasAction(SemanticsAction.tap), isTrue);
      expect(download.label, startsWith(l10n.downloadAll));
      final volume = stop(l10n.bedVolume);
      expect(volume.hasAction(SemanticsAction.increase), isTrue);
      expect(volume.value, isNotEmpty);
      semantics.dispose();
    });
  }
}
