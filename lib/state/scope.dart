import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../data/verse_library.dart';
import 'app_state.dart';

/// Gives every screen the settings, progress and verse library.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required this.verseLibrary,
    required super.child,
  }) : super(notifier: state);

  final VerseLibrary verseLibrary;

  static AppScope _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  static AppState state(BuildContext context) => _of(context).notifier!;
  static VerseLibrary library(BuildContext context) =>
      _of(context).verseLibrary;

  /// The content language: the chosen one, else the app's current locale.
  static ContentLanguage language(BuildContext context) {
    final chosen = state(context).language;
    if (chosen != null) return chosen;
    final code = Localizations.localeOf(context).languageCode;
    return ContentLanguage.values.firstWhere(
      (l) => l.name == code,
      orElse: () => ContentLanguage.en,
    );
  }
}
