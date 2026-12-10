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
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final chosen = state.language;
          return MaterialApp(
            onGenerateTitle: (c) => AppLocalizations.of(c).appName,
            debugShowCheckedModeBanner: false,
            locale: chosen == null ? null : Locale(chosen.name),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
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
              // no widget keeps a colour from the other mode.
              return Theme(
                data: buildTheme(lang, dark: dark),
                child: KeyedSubtree(
                  key: ValueKey(dark),
                  child: ReadableWidth(
                    child: UpdateBanner(service: updates, child: child!),
                  ),
                ),
              );
            },
            theme: buildTheme(ContentLanguage.en, dark: true),
            home: switch (state.mode) {
              null => const WelcomeScreen(),
              AppMode.simple => const SimpleHome(),
              AppMode.full => const FullHome(),
            },
          );
        },
      ),
    );
    final listen = this.listen;
    return listen == null ? app : ListenScope(controller: listen, child: app);
  }
}
