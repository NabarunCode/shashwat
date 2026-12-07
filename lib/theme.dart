import 'package:material_ui/material_ui.dart';

import 'data/models.dart';

/// Colours from the mockups in design/ (dark peacock teal and saffron).
abstract final class Palette {
  static const ground = Color(0xFF071C1F);
  static const surface = Color(0xFF0C2A2E);
  static const navBar = Color(0xFF0A2326);
  static const line = Color(0xFF1E4247);
  static const picture = Color(0xFF0F4A52);
  static const pictureDeep = Color(0xFF0B3A40);
  static const saffron = Color(0xFFF5A83A);
  static const teal = Color(0xFF63C6CB);
  static const rose = Color(0xFFF08AA6);
  static const text = Color(0xFFE7F0EE);
  static const textBright = Color(0xFFFFFFFF);
  static const muted = Color(0xFF9DB5B5);
  static const sanskrit = Color(0xFFC9DCDB);
}

/// Title face for the app name and Devanagari verses.
const titleFont = 'Gotu';

/// Body font for each language: Hind covers Latin and Devanagari, Hind
/// Siliguri covers Bengali.
String bodyFontFor(ContentLanguage lang) =>
    lang == ContentLanguage.bn ? 'HindSiliguri' : 'Hind';

/// The body font of the current theme, for local button text styles (a
/// button's own textStyle replaces the theme's, font family included).
String bodyFontOf(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium?.fontFamily ?? 'Hind';

ThemeData buildTheme(ContentLanguage lang) {
  final body = bodyFontFor(lang);
  const scheme = ColorScheme.dark(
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
    brightness: Brightness.dark,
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
    cardTheme: const CardThemeData(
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
    dividerTheme: const DividerThemeData(color: Palette.line, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.surface,
      contentTextStyle: TextStyle(
        fontFamily: body,
        color: Palette.text,
        fontSize: 15,
      ),
      behavior: SnackBarBehavior.floating,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.navBar,
      indicatorColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: body,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: s.contains(WidgetState.selected)
              ? Palette.saffron
              : Palette.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected)
              ? Palette.saffron
              : Palette.muted,
        ),
      ),
    ),
  );
}
