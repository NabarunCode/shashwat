// Shared setup for the UI guard tests (D27): real fonts, real verse data,
// a fixed clock, and the phone sizes we lock the design on.
import 'dart:io';

import 'package:shashwat/audio/listen_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/state/app_state.dart';

/// A phone the design is checked on.
class Phone {
  const Phone(this.name, this.size, this.fontScale);
  final String name;

  /// Logical size in dp.
  final Size size;

  /// The phone's own system font size.
  final double fontScale;

  /// Small, older phone with the biggest system text (the elder reader on a
  /// budget phone; same as the emulator test, D16).
  static const small = Phone('small', Size(360, 640), 1.3);

  /// A normal Samsung-size phone at normal text.
  static const normal = Phone('normal', Size(411, 837), 1.0);

  /// A very small, old phone (iPhone SE 1st gen / Android Go size).
  static const tiny = Phone('tiny', Size(320, 568), 1.0);

  /// A very large phone (Pixel Pro XL / Galaxy Ultra size).
  static const large = Phone('large', Size(448, 998), 1.0);

  /// A 7 inch tablet, portrait.
  static const tablet7 = Phone('tablet7', Size(600, 960), 1.0);

  /// A 10 inch tablet, portrait.
  static const tablet10 = Phone('tablet10', Size(800, 1280), 1.0);

  /// The same 10 inch tablet and a 7 inch one held sideways (D109).
  static const wide10 = Phone('wide10', Size(1280, 800), 1.0);
  static const wide7 = Phone('wide7', Size(960, 600), 1.0);

  /// Phones and tablets beyond the two main ones.
  static const others = [tiny, large, tablet7, tablet10];
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// Loads the app's real fonts and Material icons, so text and icons render
/// as on a phone instead of as boxes.
Future<void> loadAppFonts() async {
  final sdk = File(Platform.resolvedExecutable)
      .parent
      .parent
      .parent
      .parent
      .parent
      .parent
      .path;
  await _font('MaterialIcons', [
    '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
  await _font('Gotu', ['assets/fonts/Gotu-Regular.ttf']);
  await _font('Hind', [
    'assets/fonts/Hind-Regular.ttf',
    'assets/fonts/Hind-SemiBold.ttf',
    'assets/fonts/Hind-Bold.ttf',
  ]);
  await _font('HindSiliguri', [
    'assets/fonts/HindSiliguri-Regular.ttf',
    'assets/fonts/HindSiliguri-SemiBold.ttf',
    'assets/fonts/HindSiliguri-Bold.ttf',
  ]);
}

VerseLibrary? _real;

/// The full 700-verse dataset, as the phone build has it.
VerseLibrary get realLibrary =>
    _real ??= VerseLibrary.parse(File('data/gita.json').readAsStringSync());

/// Prefs for a returning reader on 13 Dec 2026 (day 7), last at 2.47.
Map<String, Object> readerPrefs({
  required String mode,
  required String lang,
  required bool dark,
  int textStep = 0,
}) => {
  'first_launch': '2026-12-07',
  'theme': dark ? 'dark' : 'light',
  'language': lang,
  'mode': mode,
  'text_step': textStep,
  'last_verse': '2.47',
  // Simple view already opened today, so it shows 2.47 (D76).
  'simple_day': '2026-12-13',
  'reveal_all': true,
  'active_days': ['2026-12-07', '2026-12-08', '2026-12-10'],
  'favourites': ['2.47'],
  // First-use hints (D41) off unless a test asks for them.
  'hints_seen': ['language', 'textSize'],
};

/// Starts the app on [phone] with [prefs] and waits for it to settle.
Future<AppState> startApp(
  WidgetTester t,
  Phone phone,
  Map<String, Object> prefs, {
  double pixelRatio = 1,
  ListenController? listen,
  DateTime Function()? clock,
}) async {
  t.view.physicalSize = phone.size * pixelRatio;
  t.view.devicePixelRatio = pixelRatio;
  t.platformDispatcher.textScaleFactorTestValue = phone.fontScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  PackageInfo.setMockInitialValues(
    appName: 'Shashwat',
    packageName: 'in.shashwat.gita',
    version: '1.1.0',
    buildNumber: '23',
    buildSignature: '',
  );
  final today = (clock ?? () => DateTime(2026, 12, 13, 9))();
  SharedPreferences.setMockInitialValues({
    'swipe_hint_seen': true,
    'hints_seen': ['language', 'textSize'],
    // Simple view already opened today, so it shows the last verse (D76).
    'simple_day':
        '${today.year}-${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}',
    // The whole-screen picture (D123) covers the screen after 3 seconds of
    // Listen; its own tests turn it on.
    'living_listen': false,
    ...prefs,
  });
  final state = AppState(
    await SharedPreferences.getInstance(),
    clock: clock ?? () => DateTime(2026, 12, 13, 9),
  );
  // A fresh tree, so a second start in one test never keeps old state.
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    ShashwatApp(state: state, library: realLibrary, listen: listen),
  );
  await t.pumpAndSettle();
  return state;
}
