import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/models.dart';

/// Colours from the mockups in design/ (dark peacock teal and saffron), and a
/// warm paper-like light set with the same roles. [Palette.isDark] is set in
/// one place, the app root's builder, from the chosen or phone brightness
/// before anything below it builds (review L11). [buildTheme] never changes it.
abstract final class Palette {
  static bool isDark = true;

  static Color _p(int dark, int light) => Color(isDark ? dark : light);

  static Color get ground => _p(0xFF071C1F, 0xFFF6F1E7);
  static Color get surface => _p(0xFF0C2A2E, 0xFFFFFFFF);
  static Color get navBar => _p(0xFF0A2326, 0xFFEFE8DA);
  static Color get line => _p(0xFF2F5C62, 0xFFC9BFA9);
  // Outlines of controls (buttons, rings, chips, empty week pills): at
  // least 3:1 on the ground and surface in both themes (D80, review L6).
  // Dividers keep [line].
  static Color get outline => _p(0xFF4A8288, 0xFF8C826D);
  // Picture cards stay a dusk scene in both modes, like a printed card.
  static const picture = Color(0xFF0F4A52);
  static const pictureDeep = Color(0xFF0B3A40);
  static const pictureSun = Color(0xFFF5A83A);
  static const pictureShell = Color(0xFF63C6CB);
  static Color get saffron => _p(0xFFF5A83A, 0xFF9A5000);
  static Color get teal => _p(0xFF63C6CB, 0xFF0B6E72);
  static Color get rose => _p(0xFFF08AA6, 0xFFC2185B);
  static Color get violet => _p(0xFFB99CFF, 0xFF6E4BD8);
  // Language-mark tiles: deep enough for white letters in both modes.
  static const tileSaffron = Color(0xFFB8651A);
  static const tileTeal = Color(0xFF0F7478);
  static const tileViolet = Color(0xFF7457D6);
  static Color get text => _p(0xFFE7F0EE, 0xFF12302F);
  static Color get textBright => _p(0xFFFFFFFF, 0xFF0A1F1E);
  static Color get muted => _p(0xFF9DB5B5, 0xFF4A6564);
  static Color get mutedSoft => _p(0xFFB7CCCB, 0xFF4A6564);
  static Color get sanskrit => _p(0xFFC9DCDB, 0xFF24504E);
}

/// Title face for the app name and Devanagari verses.
const titleFont = 'Gotu';

/// Gotu has Latin and Devanagari but no Bengali letters: titles in Bengali
/// (and any letter Gotu lacks) fall back to Hind Siliguri, then Hind.
const titleFallback = ['HindSiliguri', 'Hind'];

/// Body font for each language: Hind covers Latin and Devanagari, Hind
/// Siliguri covers Bengali.
String bodyFontFor(ContentLanguage lang) =>
    lang == ContentLanguage.bn ? 'HindSiliguri' : 'Hind';

/// The body font of the current theme, for local button text styles (a
/// button's own textStyle replaces the theme's, font family included).
String bodyFontOf(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium?.fontFamily ?? 'Hind';

/// The same ThemeData object for the same language and mode, so a rebuild
/// of the app shell does not hand every widget a "new" theme and rebuild the
/// whole app (perf audit, 11 Dec 2026: a star tap rebuilt ~2,000 widgets).
ThemeData buildTheme(ContentLanguage lang, {required bool dark}) =>
    _themes[(lang, dark)] ??= _withPalette(
      dark,
      () => _buildTheme(lang, dark: dark),
    );

/// Builds with the palette of [dark], then puts the palette back, so making
/// a theme never flips the colours of the screens on show (review L11).
T _withPalette<T>(bool dark, T Function() build) {
  final was = Palette.isDark;
  Palette.isDark = dark;
  try {
    return build();
  } finally {
    Palette.isDark = was;
  }
}

final _themes = <(ContentLanguage, bool), ThemeData>{};

ThemeData _buildTheme(ContentLanguage lang, {required bool dark}) {
  final body = bodyFontFor(lang);
  final scheme = (dark ? ColorScheme.dark : ColorScheme.light)(
    primary: Palette.saffron,
    onPrimary: Palette.ground,
    secondary: Palette.teal,
    onSecondary: Palette.ground,
    surface: Palette.ground,
    onSurface: Palette.text,
    surfaceContainer: Palette.surface,
    outline: Palette.line,
    outlineVariant: Palette.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.ground,
    fontFamily: body,
  );
  return base.copyWith(
    // Hind lacks some roman Sanskrit letters (ṅ, ṭ, ṃ...): Gotu fills them.
    textTheme: base.textTheme.apply(
      fontFamily: body,
      fontFamilyFallback: const [titleFont],
      bodyColor: Palette.text,
      displayColor: Palette.text,
    ),
    appBarTheme: AppBarTheme(
      // The verse page's header is see-through: said, not guessed from it.
      systemOverlayStyle: barStyle(dark: Palette.isDark),
      backgroundColor: Palette.ground,
      foregroundColor: Palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: body,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Palette.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: Palette.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: Palette.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: TextStyle(fontFamily: body, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.text,
        textStyle: TextStyle(fontFamily: body, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: TextStyle(fontFamily: body)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        textStyle: TextStyle(fontFamily: body, fontSize: 16),
      ),
    ),
    dividerTheme: DividerThemeData(color: Palette.line, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.surface,
      contentTextStyle: TextStyle(
        fontFamily: body,
        color: Palette.text,
        fontSize: 15,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: Palette.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.navBar,
      indicatorColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: body,
          fontSize: 13,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: s.contains(WidgetState.selected)
              ? Palette.teal
              : Palette.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected)
              ? Palette.teal
              : Palette.muted,
        ),
      ),
    ),
    // Teal marks what you can tap or have chosen; saffron is the brand and
    // the one main button (D23).
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.ground : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.teal : null,
      ),
    ),
  );
}

/// The phone's own bars over a [dark] or light top edge; the bar at the
/// bottom follows [darkBottom], or the same.
SystemUiOverlayStyle barStyle({required bool dark, bool? darkBottom}) =>
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: darkBottom ?? dark
          ? Brightness.light
          : Brightness.dark,
    );
