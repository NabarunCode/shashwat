import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'data/verse_library.dart';
import 'l10n/app_localizations.dart';
import 'screens/full_home.dart';
import 'screens/simple_home.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'state/scope.dart';
import 'theme.dart';

class ShashwatApp extends StatelessWidget {
  const ShashwatApp({super.key, required this.state, required this.library});

  final AppState state;
  final VerseLibrary library;

  @override
  Widget build(BuildContext context) {
    return AppScope(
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
              return Theme(data: buildTheme(lang), child: child!);
            },
            theme: buildTheme(ContentLanguage.en),
            home: switch (state.mode) {
              null => const WelcomeScreen(),
              AppMode.simple => const SimpleHome(),
              AppMode.full => const FullHome(),
            },
          );
        },
      ),
    );
  }
}
