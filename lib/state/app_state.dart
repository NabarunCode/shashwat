import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';

enum AppMode { simple, full }

/// Full reading (every verse) or the Wisdom path (teaching verses only).
enum ReadingPath { full, wisdom }

/// Light or dark: follow the phone (default), or fixed.
enum ThemeChoice { phone, dark, light }

/// Settings and reading progress. Everything lives on the phone in
/// SharedPreferences: no account, no server, nothing leaves the device.
class AppState extends ChangeNotifier {
  AppState(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final first = _prefs.getString(_kFirstLaunch);
    _firstLaunch = first == null ? _today() : DateTime.parse(first);
    if (first == null) {
      _prefs.setString(_kFirstLaunch, _dateKey(_firstLaunch));
    }
  }

  static Future<AppState> load() async =>
      AppState(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  late final DateTime _firstLaunch;

  static const _kMode = 'mode';
  static const _kLanguage = 'language';
  static const _kTranslationMode = 'translation_mode';
  static const _kSimpleTextStep = 'simple_text_step';
  static const _kFirstLaunch = 'first_launch';
  static const _kActiveDays = 'active_days';
  static const _kReadVerses = 'read_verses';
  static const _kRevealAll = 'reveal_all';
  static const _kFullSanskrit = 'full_sanskrit';
  static const _kTheme = 'theme';
  static const _kPath = 'reading_path';

  DateTime get now => _clock();
  DateTime get firstLaunch => _firstLaunch;

  /// Null until the person picks Simple or Full at first launch.
  AppMode? get mode => _enum(AppMode.values, _prefs.getString(_kMode));
  set mode(AppMode? m) => _set(_kMode, m?.name);

  /// Null means "follow the phone's language" (falling back to English).
  ContentLanguage? get language =>
      _enum(ContentLanguage.values, _prefs.getString(_kLanguage));
  set language(ContentLanguage? l) => _set(_kLanguage, l?.name);

  ReadingPath get readingPath =>
      _enum(ReadingPath.values, _prefs.getString(_kPath)) ?? ReadingPath.full;
  set readingPath(ReadingPath p) => _set(_kPath, p.name);
  bool get wisdomOnly => readingPath == ReadingPath.wisdom;

  ThemeChoice get themeChoice =>
      _enum(ThemeChoice.values, _prefs.getString(_kTheme)) ?? ThemeChoice.phone;
  set themeChoice(ThemeChoice c) => _set(_kTheme, c.name);

  TranslationMode get translationMode =>
      _enum(TranslationMode.values, _prefs.getString(_kTranslationMode)) ??
      TranslationMode.plain;
  set translationMode(TranslationMode m) => _set(_kTranslationMode, m.name);

  /// Simple mode text sizes, from the plan: 19 to 24 px body text.
  static const simpleTextSizes = [19.0, 21.0, 24.0];
  int get simpleTextStep => (_prefs.getInt(_kSimpleTextStep) ?? 1).clamp(
    0,
    simpleTextSizes.length - 1,
  );
  double get simpleTextSize => simpleTextSizes[simpleTextStep];
  void cycleSimpleTextSize() {
    _prefs.setInt(
      _kSimpleTextStep,
      (simpleTextStep + 1) % simpleTextSizes.length,
    );
    notifyListeners();
  }

  // Progress ---------------------------------------------------------------

  Set<String> get activeDays =>
      (_prefs.getStringList(_kActiveDays) ?? const []).toSet();
  Set<String> get readVerses =>
      (_prefs.getStringList(_kReadVerses) ?? const []).toSet();

  /// Called when a verse is opened or listened to. Marks today active.
  void markRead(String verseId) {
    final days = activeDays..add(_dateKey(_today()));
    final read = readVerses..add(verseId);
    _prefs.setStringList(_kActiveDays, days.toList()..sort());
    _prefs.setStringList(_kReadVerses, read.toList());
    notifyListeners();
  }

  /// Days this week (Monday first) that were active, as 7 booleans.
  List<bool> thisWeek() {
    final today = _today();
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = activeDays;
    return [
      for (var i = 0; i < 7; i++)
        days.contains(_dateKey(monday.add(Duration(days: i)))),
    ];
  }

  /// Index of today in [thisWeek], 0 for Monday.
  int get todayIndex => _today().weekday - 1;

  /// Gradual reveal in Full mode: rhythm after 3 active days, picture cards
  /// after the first week.
  bool get showRhythm => revealAll || activeDays.length >= 3;
  bool get showCards =>
      revealAll || _today().difference(_firstLaunch).inDays >= 7;

  /// Show every line of the Sanskrit verse. Off by default: the meaning comes
  /// first and the Sanskrit shows its first line with "Show full verse".
  /// Opening it once keeps it open; Settings has the same switch.
  bool get fullSanskrit => _prefs.getBool(_kFullSanskrit) ?? false;
  set fullSanskrit(bool v) {
    _prefs.setBool(_kFullSanskrit, v);
    notifyListeners();
  }

  /// Testers' switch (Settings, debug builds) to see every feature at once.
  bool get revealAll => _prefs.getBool(_kRevealAll) ?? false;
  set revealAll(bool v) {
    _prefs.setBool(_kRevealAll, v);
    notifyListeners();
  }

  // Helpers ----------------------------------------------------------------

  DateTime _today() {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _set(String key, String? value) {
    if (value == null) {
      _prefs.remove(key);
    } else {
      _prefs.setString(key, value);
    }
    notifyListeners();
  }

  static T? _enum<T extends Enum>(List<T> values, String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}
