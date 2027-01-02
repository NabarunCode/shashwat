import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'audio/listen_controller.dart';
import 'data/models.dart';
import 'data/verse_library.dart';
import 'l10n/app_localizations.dart';
import 'screens/full_home.dart';
import 'screens/simple_home.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'state/scope.dart';
import 'theme.dart';
import 'update/update_banner.dart';
import 'widgets/readable_width.dart';

class ShashwatApp extends StatelessWidget {
  const ShashwatApp({
    super.key,
    required this.state,
    required this.library,
    this.updates,
    this.listen,
  });

  final AppState state;
  final VerseLibrary library;

  /// Checks Google Play for a newer version (null in tests and debug runs).
  final UpdateService? updates;

  /// Listen mode (D31, D42). Null in tests: the button shows, does nothing.
  final ListenController? listen;

  @override
  Widget build(BuildContext context) {
    final app = AppScope(
      state: state,
      verseLibrary: library,
      child: _AppShell(
        state: state,
        builder: (context) {
          final chosen = state.language;
          return MaterialApp(
            onGenerateTitle: (c) => AppLocalizations.of(c).appName,
            debugShowCheckedModeBanner: false,
            locale: chosen == null ? null : Locale(chosen.name),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: _delegates,
            builder: (context, child) {
              // Theme follows the language so Bengali gets Hind Siliguri.
              final lang = AppScope.language(context);
              final dark = switch (state.themeChoice) {
                ThemeChoice.dark => true,
                ThemeChoice.light => false,
                ThemeChoice.phone =>
                  MediaQuery.platformBrightnessOf(context) == Brightness.dark,
              };
              // The key rebuilds every screen when light and dark flip, so
              // no widget keeps a colour from the other mode. The navigator
              // has a global key, so the open screen survives the flip
              // (tested in widget_test.dart).
              // The one place the palette is chosen (review L11).
              Palette.isDark = dark;
              return Theme(
                data: buildTheme(lang, dark: dark),
                // The banner sits above the key, so a light/dark flip keeps
                // "Later" (review M13); it rebuilds with the new colours.
                child: UpdateBanner(
                  service: updates,
                  child: KeyedSubtree(
                    key: ValueKey(dark),
                    // The phone's clock and icons stay readable on every
                    // screen: white on dark, dark on light. Without this
                    // they kept the last screen's colour (found with D123).
                    child: AnnotatedRegion<SystemUiOverlayStyle>(
                      value: barStyle(dark: dark),
                      child: ReadableWidth(child: child!),
                    ),
                  ),
                ),
              );
            },
            theme: buildTheme(ContentLanguage.en, dark: true),
            home: const _Home(),
          );
        },
      ),
    );
    final listen = this.listen;
    final scoped = listen == null
        ? app
        : ListenScope(controller: listen, child: app);
    return _RefreshOnResume(state: state, child: scoped);
  }
}

/// The home screen for the chosen view. It follows [AppScope] itself:
/// the navigator keeps its first page, so a new `home` on MaterialApp
/// alone would not swap it.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => switch (AppScope.state(context).mode) {
    null => const WelcomeScreen(),
    AppMode.simple => const SimpleHome(),
    AppMode.full => const FullHome(),
  };
}

const _delegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// Rebuilds the app shell (MaterialApp, theme, home screen) only when the
/// language, view or theme changes. A star, a verse marked read or Listen
/// starting used to rebuild every widget in the app (perf audit, 11 Dec
/// 2026); screens that show such state follow [AppScope] themselves.
class _AppShell extends StatefulWidget {
  const _AppShell({required this.state, required this.builder});

  final AppState state;
  final WidgetBuilder builder;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  late Object _key;

  Object _shellKey() {
    final s = widget.state;
    return (s.language, s.mode, s.themeChoice);
  }

  void _changed() {
    final k = _shellKey();
    if (k != _key) setState(() => _key = k);
  }

  @override
  void initState() {
    super.initState();
    _key = _shellKey();
    widget.state.addListener(_changed);
  }

  @override
  void didUpdateWidget(_AppShell old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) {
      old.state.removeListener(_changed);
      widget.state.addListener(_changed);
      _key = _shellKey();
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// Tells [AppState] when the app returns to the front, so a new day shows.
class _RefreshOnResume extends StatefulWidget {
  const _RefreshOnResume({required this.state, required this.child});

  final AppState state;
  final Widget child;

  @override
  State<_RefreshOnResume> createState() => _RefreshOnResumeState();
}

class _RefreshOnResumeState extends State<_RefreshOnResume> {
  late final AppLifecycleListener _listener;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: () {
        widget.state.refreshIfNewDay();
        _planMidnight();
      },
      // No timer while the app is away; resume checks the day anyway.
      onPause: () => _midnight?.cancel(),
    );
    _planMidnight();
  }

  /// With the app left open across midnight, the date and the day's verse
  /// change a few seconds after 12:00 AM, not only on the next resume
  /// (review L5).
  void _planMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 5);
    _midnight = Timer(next.difference(now), () {
      widget.state.refreshIfNewDay();
      _planMidnight();
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
