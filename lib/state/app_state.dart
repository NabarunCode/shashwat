import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/audio_store.dart';
import '../audio/listen_controller.dart';
import '../data/eighteen_days.dart';
import '../data/models.dart';

enum AppMode { simple, full }

/// Full reading (every verse) or the Wisdom path (teaching verses only).
enum ReadingPath { full, wisdom }

/// Light or dark: follow the phone (default), or fixed.
enum ThemeChoice { phone, dark, light }

/// First-use hints on header buttons (D41). The swipe hint (D30) keeps its
/// own flag.
/// [playsOn] is the "Listen continuously" tip (D93, on by default since
/// D98); a new name, so readers who saw the older "turn it on" tip see it.
/// [fullView] points at Simple view's "Full view" link once, on day 3 (D120).
enum HintKind { language, textSize, playsOn, fullView }

/// Settings and reading progress. Everything lives on the phone in
/// SharedPreferences: no account, no server, nothing leaves the device.
class AppState extends ChangeNotifier implements ListenSettings {
  AppState(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    // A damaged or future date must never stop the app opening, or give
    // negative day counts: fall back to today and save that.
    final first = _prefs.getString(_kFirstLaunch);
    final parsed = first == null ? null : DateTime.tryParse(first);
    final today = _today();
    _firstLaunch = parsed == null || parsed.isAfter(today)
        ? today
        : DateTime(parsed.year, parsed.month, parsed.day);
    if (parsed == null || parsed.isAfter(today)) {
      _prefs.setString(_kFirstLaunch, _dateKey(_firstLaunch));
      // A new install starts on the Wisdom path (D45), written out so the
      // getter's default (full) never flips anyone who installed earlier.
      if (_prefs.getString(_kPath) == null) {
        _prefs.setString(_kPath, ReadingPath.wisdom.name);
      }
    }
    // Once, on the first open of the version that has this (D99, his call
    // 24 Dec): "Listen continuously" goes back to on for everyone, also for
    // a tester who had switched it off. Any choice made after that is kept.
    if (!(_prefs.getBool(_kListenOnReset) ?? false)) {
      _prefs.remove(_kListenOn);
      _prefs.setBool(_kListenOnReset, true);
    }
    _shownDay = today;
  }

  late DateTime _shownDay;

  /// Called when the app comes back to the front. If the date changed while
  /// it sat in the background (opened from recents next morning), screens
  /// rebuild so Today shows today's verse and date, not yesterday's.
  void refreshIfNewDay() {
    final today = _today();
    if (today == _shownDay) return;
    _shownDay = today;
    notifyListeners();
  }

  /// The app's own start: counts the open, for hints spread over the first
  /// days (D41). Tests build [AppState] directly, so their count stays 0.
  static Future<AppState> load() async {
    final state = AppState(await SharedPreferences.getInstance());
    state._prefs.setInt(_kOpens, state.opens + 1);
    return state;
  }

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  late final DateTime _firstLaunch;

  static const _kMode = 'mode';
  static const _kLanguage = 'language';
  static const _kTranslationMode = 'translation_mode';
  static const _kTextStep = 'text_step';
  static const _kLastVerse = 'last_verse';
  static const _kFavourites = 'favourites';
  static const _kFirstLaunch = 'first_launch';
  static const _kActiveDays = 'active_days';
  static const _kReadVerses = 'read_verses';
  static const _kRevealAll = 'reveal_all';
  static const _kFullSanskrit = 'full_sanskrit';
  static const _kTheme = 'theme';
  static const _kPath = 'reading_path';
  static const _kShowRoman = 'show_roman';
  static const _kSwipeHintSeen = 'swipe_hint_seen';
  static const _kHintsSeen = 'hints_seen';
  static const _kOpens = 'opens';
  static const _kFullViewTip = 'full_view_tip';
  static const _kSanskritVoice = 'sanskrit_voice';
  static const _kBedOn = 'bed_on';
  static const _kListenOn = 'listen_continuously';
  static const _kListenOnReset = 'listen_on_reset';
  static const _kListened = 'listened_count';
  static const _kBedVolume = 'bed_volume';
  static const _kFestivalClosed = 'festival_closed';
  static const _kReminderOn = 'reminder_on';
  static const _kReminderMinutes = 'reminder_minutes';

  DateTime get now => _clock();

  /// The day Simple view shows: today, except while Listen still plays a
  /// verse from before midnight (release probe, 24 Dec). Then the page,
  /// its date and Back stay on that day until Listen ends.
  DateTime get simpleNow {
    final held = simpleDay;
    if (_listening && held != null && held != todayKey) {
      final d = DateTime.tryParse(held);
      if (d != null) return DateTime(d.year, d.month, d.day, 12);
    }
    return now;
  }

  DateTime get firstLaunch => _firstLaunch;

  /// Null until the person picks a language at first launch (D120).
  AppMode? get mode => _enum(AppMode.values, _prefs.getString(_kMode));
  set mode(AppMode? m) {
    // Someone who opens Full view has found it: no tip needed (D120).
    if (m == AppMode.full) _prefs.remove(_kFullViewTip);
    _set(_kMode, m?.name);
  }

  /// The first open asks only for the language, then shows today's verse in
  /// Simple view (D120). Readers from before keep the view they chose.
  void start(ContentLanguage l) {
    _prefs.setString(_kLanguage, l.name);
    _prefs.setBool(_kFullViewTip, true);
    mode = AppMode.simple;
  }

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

  /// Word and Everyday are hidden until their text exists (D23), so a saved
  /// choice of either falls back to Plain.
  TranslationMode get translationMode {
    final m = _enum(
      TranslationMode.values,
      _prefs.getString(_kTranslationMode),
    );
    return m == null ||
            m == TranslationMode.word ||
            m == TranslationMode.everyday
        ? TranslationMode.plain
        : m;
  }

  set translationMode(TranslationMode m) => _set(_kTranslationMode, m.name);

  /// Text size for reading, shared by Simple and Full view. The button
  /// shows the level ("1×", "1.25×" ...) so people know where they are.
  static const textScales = [1.0, 1.25, 1.5, 1.75];
  int get textStep =>
      (_prefs.getInt(_kTextStep) ?? 0).clamp(0, textScales.length - 1);
  double get textScale => textScales[textStep];

  /// "1×", "1.25×", "1.5×", "1.75×".
  String get textScaleLabel {
    final s = textScale;
    final n = s == s.roundToDouble() ? s.toStringAsFixed(0) : '$s';
    return '$n×';
  }

  /// Simple mode body text: 20 px at 1×, up to 35 px.
  double get simpleTextSize => 20 * textScale;

  /// The A+ button: one step bigger, and from the biggest back to 1×.
  void cycleTextSize() => _setTextStep((textStep + 1) % textScales.length);

  /// Pinch (D41): one step bigger or smaller, stopping at 1× and 1.75×
  /// (never wrapping). Returns false when already at that end.
  bool stepTextSize(int delta) {
    final next = (textStep + delta).clamp(0, textScales.length - 1);
    if (next == textStep) return false;
    _setTextStep(next);
    return true;
  }

  void _setTextStep(int step) {
    _prefs.setInt(_kTextStep, step);
    // Someone who changes the size already knows how: no hint needed.
    _hintSeen(HintKind.textSize);
    if (_activeHint == HintKind.textSize) _activeHint = null;
    notifyListeners();
  }

  /// The verse the person last had open, in either view, so the app opens
  /// where they left off. Null before they move away from today's verse.
  String? get lastVerseId => _prefs.getString(_kLastVerse);
  set lastVerseId(String? id) {
    if (id == lastVerseId) return;
    // Any move to another verse ends the "Continue at" offer (D76).
    continueFrom = null;
    // Leaving the passage or list ends it.
    if (_simpleScope != null && (id == null || !_simpleScope!.contains(id))) {
      _simpleScope = null;
    }
    _set(_kLastVerse, id);
  }

  /// The view switch keeps the verse on screen (D78, 19 Dec 2026): Full
  /// view opens on this verse's page when it is not today's daily item.
  /// Read once by Full view's home, then cleared.
  String? fullOpensAt;

  /// The daily item Full view's Daily verse shows now, so Settings' view
  /// switch can carry it to Simple (19 Dec 2026). Memory only.
  String? dailyShown;

  /// Full verse pages open above the tabs; while one is, it is the verse
  /// on screen ([lastVerseId]), not the daily item.
  int versePages = 0;

  /// Simple view's first open of a new day shows today's verse (D76); the
  /// verse the reader was on is offered as "Continue at 4.5" until they
  /// move or tap it. Memory only.
  String? continueFrom;

  /// "Continue at 4.5" tapped: back to the last verse (D76).
  void takeContinue() {
    continueFrom = null;
    notifyListeners();
  }

  /// The festival card of [day] was closed (D118); the next one shows again.
  bool festivalClosed(DateTime day) =>
      _prefs.getString(_kFestivalClosed) == _dateKey(day);
  void closeFestival(DateTime day) => _set(_kFestivalClosed, _dateKey(day));

  /// The day Simple view last opened, so a new day starts on today's verse.
  String? get simpleDay => _prefs.getString(_kSimpleDay);
  set simpleDay(String? d) {
    if (d == null) {
      _prefs.remove(_kSimpleDay);
    } else {
      _prefs.setString(_kSimpleDay, d);
    }
  }

  static const _kSimpleDay = 'simple_day';

  /// Today as Simple view counts days (the same key as the active days).
  String get todayKey => _dateKey(_today());

  /// Called as Simple view builds: on the first open of a new day it shows
  /// today's verse and offers the last one (D76). True when it should show
  /// today's verse.
  bool simpleStartsToday(String todayId) {
    final day = todayKey;
    // Settings > Advanced can turn it off (D76, D80).
    if (!todayEachDay) {
      simpleDay = day;
      continueFrom = null;
      return false;
    }
    // Midnight while Listen plays (release probe, 24 Dec): the page stays on
    // the verse that is sounding; the new day starts once Listen ends.
    if (simpleDay != day && _listening && simpleDay != null) {
      return continueFrom != null;
    }
    if (simpleDay != day) {
      simpleDay = day;
      final last = lastVerseId;
      if (last != null && last != todayId) continueFrom = last;
    }
    return continueFrom != null;
  }

  /// A tap on the daily reminder (review H2, 19 Dec 2026): both views open
  /// the verse it showed. Simple view shows [lastVerseId]; Full view's
  /// Daily verse moves to [reminderVerse] when [reminderTaps] changes, and
  /// any screen on top of the home screen closes.
  String? get reminderVerse => _reminderVerse;
  String? _reminderVerse;
  int get reminderTaps => _reminderTaps;
  int _reminderTaps = 0;
  void openFromReminder(String verseId) {
    _reminderVerse = verseId;
    _reminderTaps++;
    lastVerseId = verseId;
    notifyListeners();
  }

  /// The passage or list Simple view is walking (D29, D46): a passage,
  /// Favourites or a feeling's verses, in order. Previous and Next follow
  /// it instead of the reading path, so a passage shows every verse on the
  /// Wisdom path too. Kept in memory only; cleared when the reader
  /// moves to a verse outside it.
  List<String>? _simpleScope;
  List<String>? get simpleScope => _simpleScope;
  set simpleScope(List<String>? ids) => setSimpleScope(ids);

  /// [day]: the list is a day of the 18 days (D121).
  void setSimpleScope(List<String>? ids, {int? day}) {
    _simpleScope = ids;
    _simpleDaysDay = day;
    notifyListeners();
  }

  /// Set by "Read the full passage" in Simple view (D87): the home pager
  /// arrives on the passage's first verse by sliding back from the verse
  /// after it, like Previous, so the move shows. Memory only, used once.
  bool simpleSlideBack = false;

  /// Favourite verses, saved on the phone.
  List<String> get favourites => _prefs.getStringList(_kFavourites) ?? const [];
  bool isFavourite(String id) => favourites.contains(id);
  void toggleFavourite(String id) {
    final list = [...favourites];
    if (!list.remove(id)) list.add(id);
    _prefs.setStringList(_kFavourites, list);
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
    if (daysStarted && eighteenDaysIds.contains(verseId)) {
      _prefs.setStringList(_kDaysRead, [
        ...{...daysRead, verseId},
      ]);
    }
    notifyListeners();
  }

  // The Gita in 18 days (D121) ------------------------------------------

  static const _kDaysOn = 'days18_on';
  static const _kDaysRead = 'days18_read';
  static const _kDaysWheel = 'days18_wheel';

  /// The reader has started, perhaps stopped for now, or finished.
  bool get daysStarted => _prefs.containsKey(_kDaysOn);

  /// Started and not put aside: the home screen shows "Day 4 of 18".
  bool get daysOn => _prefs.getBool(_kDaysOn) ?? false;
  set daysOn(bool v) {
    if (daysStarted && v == daysOn) return;
    _prefs.setBool(_kDaysOn, v);
    notifyListeners();
  }

  /// The pages read since the start. Verses read before it do not count, so
  /// a regular reader still has all 18 days to walk. No dates are kept: a
  /// missed day changes nothing.
  Set<String> get daysRead =>
      (_prefs.getStringList(_kDaysRead) ?? const []).toSet();

  Set<int> get daysDone {
    final read = daysRead;
    return {
      for (var d = 1; d <= 18; d++)
        if (read.containsAll(dayVerseIds(d))) d,
    };
  }

  /// The first day still to read; null once all 18 are done.
  int? get daysCurrent {
    final done = daysDone;
    for (var d = 1; d <= 18; d++) {
      if (!done.contains(d)) return d;
    }
    return null;
  }

  /// Days whose spoke the reader has seen drawn (D61).
  Set<int> get daysWheelSeen => {
    for (final d in _prefs.getStringList(_kDaysWheel) ?? const <String>[])
      int.parse(d),
  };
  set daysWheelSeen(Set<int> v) =>
      _prefs.setStringList(_kDaysWheel, [for (final d in v) '$d']);

  /// "Start again from day 1", after the last day.
  void restartDays() {
    _prefs.remove(_kDaysRead);
    _prefs.remove(_kDaysWheel);
    _prefs.setBool(_kDaysOn, true);
    notifyListeners();
  }

  /// The day whose verses Simple view is walking (with [simpleScope]).
  /// Memory only.
  int? get simpleDaysDay => _simpleScope == null ? null : _simpleDaysDay;
  int? _simpleDaysDay;

  /// First day of the rhythm week. In the first 7 days after install the
  /// week starts on the install day, so nobody starts a week already behind
  /// (D23); after that, weeks start on Monday.
  DateTime get weekStart {
    final today = _today();
    if (_daysBetween(_firstLaunch, today) < 7) return _firstLaunch;
    return _addDays(today, -(today.weekday - 1));
  }

  /// Days of this rhythm week that were active, as 7 booleans.
  List<bool> thisWeek() {
    final start = weekStart;
    final days = activeDays;
    return [
      for (var i = 0; i < 7; i++) days.contains(_dateKey(_addDays(start, i))),
    ];
  }

  /// Index of today in [thisWeek].
  int get todayIndex => _daysBetween(weekStart, _today());

  /// Gradual reveal in Full mode: rhythm after 3 active days, picture cards
  /// after the first week.
  bool get showRhythm => revealAll || activeDays.length >= 3;
  bool get showCards => revealAll || _daysBetween(_firstLaunch, _today()) >= 7;

  /// Show every line of the Sanskrit verse. Off by default: the meaning comes
  /// first and the Sanskrit shows its first line with "Show full verse".
  /// Opening it once keeps it open; Settings has the same switch.
  bool get fullSanskrit => _prefs.getBool(_kFullSanskrit) ?? false;
  set fullSanskrit(bool v) {
    _prefs.setBool(_kFullSanskrit, v);
    notifyListeners();
  }

  /// A roman-letter (IAST) line under the Sanskrit on the verse screen, for
  /// pronunciation. On by default (D23).
  bool get showRoman => _prefs.getBool(_kShowRoman) ?? true;
  set showRoman(bool v) {
    _prefs.setBool(_kShowRoman, v);
    notifyListeners();
  }

  /// Settings > Advanced (D80): Simple view opens on today's verse each
  /// new day (D76). On by default.
  bool get todayEachDay => _prefs.getBool(_kTodayEachDay) ?? true;
  set todayEachDay(bool v) {
    _prefs.setBool(_kTodayEachDay, v);
    notifyListeners();
  }

  static const _kTodayEachDay = 'today_each_day';

  /// Settings > Advanced (D80): chapter audio and "Download all" may use
  /// mobile data too. Off by default (Wi-Fi only, D31, review H6).
  bool get mobileData => _prefs.getBool(_kMobileData) ?? false;
  set mobileData(bool v) {
    _prefs.setBool(_kMobileData, v);
    notifyListeners();
  }

  static const _kMobileData = 'mobile_data';

  /// The one-time "On mobile data, Listen gets the next 3 verses" note
  /// (D80) has been shown.
  bool get mobileNoteSeen => _prefs.getBool(_kMobileNoteSeen) ?? false;
  void markMobileNoteSeen() => _prefs.setBool(_kMobileNoteSeen, true);

  static const _kMobileNoteSeen = 'mobile_note_seen';

  // Listen (D31, D39) -----------------------------------------------------

  /// Aryan's spoken Sanskrit by default; the chant if chosen in Settings.
  @override
  SanskritVoice get sanskritVoice =>
      _enum(SanskritVoice.values, _prefs.getString(_kSanskritVoice)) ??
      SanskritVoice.spoken;
  set sanskritVoice(SanskritVoice v) => _set(_kSanskritVoice, v.name);

  // Chapter wheel (D61): finished chapters whose spoke the reader has seen
  // drawn, per reading path. Null until the wheel first shows, so chapters
  // finished before this build never replay.
  Set<int>? get wheelSeen {
    final list = _prefs.getStringList('wheel_seen_${readingPath.name}');
    return list?.map(int.parse).toSet();
  }

  /// Saved quietly: the wheel animates on its own, nothing else rebuilds.
  set wheelSeen(Set<int>? v) => _prefs.setStringList(
    'wheel_seen_${readingPath.name}',
    [for (final c in (v ?? const <int>{}).toList()..sort()) '$c'],
  );

  // Daily reminder (D59): off until the reader turns it on; 7:30 AM default.
  bool get reminderOn => _prefs.getBool(_kReminderOn) ?? false;
  set reminderOn(bool v) {
    _prefs.setBool(_kReminderOn, v);
    notifyListeners();
  }

  /// Minutes after midnight, local time.
  int get reminderMinutes => _prefs.getInt(_kReminderMinutes) ?? 7 * 60 + 30;
  set reminderMinutes(int v) {
    _prefs.setInt(_kReminderMinutes, v);
    notifyListeners();
  }

  /// Settings "Listen continuously" (D93): Listen plays on, verse after
  /// verse, to the end of the chapter. On by default (D98, his call 23 Dec):
  /// a reader who set the switch keeps their choice.
  bool get listenContinuously => _prefs.getBool(_kListenOn) ?? true;
  set listenContinuously(bool v) {
    _prefs.setBool(_kListenOn, v);
    if (_activeHint == HintKind.playsOn) _activeHint = null;
    notifyListeners();
  }

  /// "Listen to this chapter" (D93): the verse page it opened starts
  /// Listen as soon as its button is on screen. Not saved.
  String? chapterListenAt;

  /// Verses heard to the end, for the "Listen continuously" tip (D93).
  int get listenedCount => _prefs.getInt(_kListened) ?? 0;
  void countListened() {
    final n = listenedCount;
    // Only the first few matter: the tip waits for one.
    if (n < 3) _prefs.setInt(_kListened, n + 1);
  }

  /// The quiet background track under the voice, once one is chosen (D31).
  @override
  bool get bedOn => _prefs.getBool(_kBedOn) ?? true;
  set bedOn(bool v) {
    _prefs.setBool(_kBedOn, v);
    notifyListeners();
  }

  /// Background volume, 0.1 to 1 (1 = as mixed, about 20 dB under the voice).
  @override
  double get bedVolume => _prefs.getDouble(_kBedVolume) ?? 1.0;
  set bedVolume(double v) {
    _prefs.setDouble(_kBedVolume, v.clamp(0.1, 1.0));
    notifyListeners();
  }

  /// The one-time "swipe to see the next verse" hint has been seen (D30).
  bool get swipeHintSeen => _prefs.getBool(_kSwipeHintSeen) ?? false;
  set swipeHintSeen(bool v) {
    if (v == swipeHintSeen) return;
    _prefs.setBool(_kSwipeHintSeen, v);
    notifyListeners();
  }

  // First-use hints (D41) -------------------------------------------------

  /// How many times the app has been opened on this phone.
  int get opens => _prefs.getInt(_kOpens) ?? 0;

  final DateTime _sessionStart = DateTime.now();

  /// Time since this open of the app. No hint shows in the first 10 s.
  Duration get sessionAge => DateTime.now().difference(_sessionStart);
  static const hintQuietStart = Duration(seconds: 10);

  /// The hint showing now, if any. Only one at a time.
  HintKind? get activeHint => _activeHint;
  HintKind? _activeHint;

  /// Set once a hint has shown in this open of the app: one per open, so
  /// they spread over the first days.
  bool _hintShownThisOpen = false;

  /// The day that hint showed. Phones keep an app open for days, so the Full
  /// view tip also shows when the last hint was on an earlier day (D120).
  String? _hintShownOn;

  /// True while audio plays (set by the player). Hints wait.
  bool get listening => _listening;
  bool _listening = false;
  set listening(bool v) {
    if (v == _listening) return;
    _listening = v;
    final hiding = v && _activeHint != null;
    if (v) _activeHint = null;
    // Only the first-use hints care. Once every hint is seen, Listen
    // starting or stopping changes nothing on screen, so it no longer
    // rebuilds the app (perf audit, 11 Dec 2026).
    // Listen ended after midnight: Simple view moves to the new day now.
    final heldDay = !v && simpleDay != null && simpleDay != todayKey;
    if (hiding || anyHintPending || heldDay) notifyListeners();
  }

  bool hintSeen(HintKind k) =>
      (_prefs.getStringList(_kHintsSeen) ?? const []).contains(k.name);

  /// [k] can still show: not seen, and for the Listen tip (D93, D98), the
  /// reader has heard a verse to the end, Listen plays on, and they never
  /// set the switch themselves (then they know it). The Full view tip
  /// (D120) is only for readers who were started in Simple view and have not
  /// opened Full view yet.
  bool hintPending(HintKind k) =>
      !hintSeen(k) &&
      switch (k) {
        HintKind.playsOn =>
          listenContinuously &&
              !_prefs.containsKey(_kListenOn) &&
              listenedCount > 0,
        HintKind.fullView => _prefs.getBool(_kFullViewTip) ?? false,
        HintKind.language || HintKind.textSize => true,
      };

  /// The third day since the app was first opened, or any later one (D120).
  bool get fromDayThree => _daysBetween(_firstLaunch, _today()) >= 2;

  bool get anyHintPending => HintKind.values.any(hintPending);

  // How many of each hint's targets are on screen. The Listen tip (D93)
  // only shows where a Listen button that plays on is mounted.
  final Map<HintKind, int> _hintTargets = {};
  bool hasHintTarget(HintKind k) => (_hintTargets[k] ?? 0) > 0;

  void hintTargetMounted(HintKind k) {
    _hintTargets[k] = (_hintTargets[k] ?? 0) + 1;
    // A target that comes later (Next to a verse that plays on) asks the
    // screen to look again, after this build.
    if (k == HintKind.playsOn && _activeHint == null && hintPending(k)) {
      scheduleMicrotask(notifyListeners);
    }
  }

  void hintTargetGone(HintKind k) =>
      _hintTargets[k] = ((_hintTargets[k] ?? 1) - 1).clamp(0, 1 << 20);

  /// Shows [k] if it was never shown, nothing else is showing, no other hint
  /// showed in this open, and audio is not playing. It counts as seen from
  /// the moment it shows, so it shows once.
  bool showHint(HintKind k) {
    final had =
        _hintShownThisOpen &&
        (k != HintKind.fullView || _hintShownOn == todayKey);
    if (_activeHint != null || had || _listening) return false;
    if (hintSeen(k)) return false;
    _activeHint = k;
    _hintShownThisOpen = true;
    _hintShownOn = todayKey;
    _hintSeen(k);
    notifyListeners();
    return true;
  }

  /// Hides [k] (the control was used, the bubble tapped, or time ran out).
  void dismissHint(HintKind k) {
    final wasActive = _activeHint == k;
    if (wasActive) _activeHint = null;
    if (_hintSeen(k) || wasActive) notifyListeners();
  }

  /// Settings, "Show tips again": every hint, swipe included, shows again.
  /// The Full view tip only in Simple view, where its link is.
  void resetHints() {
    _prefs.setBool(_kFullViewTip, mode == AppMode.simple);
    _prefs.remove(_kHintsSeen);
    _prefs.setBool(_kSwipeHintSeen, false);
    _activeHint = null;
    _hintShownThisOpen = false;
    notifyListeners();
  }

  /// Marks [k] seen; true if it was not before.
  bool _hintSeen(HintKind k) {
    final seen = _prefs.getStringList(_kHintsSeen) ?? const [];
    if (seen.contains(k.name)) return false;
    _prefs.setStringList(_kHintsSeen, [...seen, k.name]);
    return true;
  }

  /// Settings, "Show tips" switch: on while any tip is still to come.
  /// Turning it on shows every tip again; off marks them all seen.
  bool get tipsOn => !swipeHintSeen || anyHintPending;
  set tipsOn(bool v) {
    if (v) return resetHints();
    _prefs.setStringList(_kHintsSeen, [
      for (final k in HintKind.values) k.name,
    ]);
    _prefs.setBool(_kSwipeHintSeen, true);
    _activeHint = null;
    notifyListeners();
  }

  // Quiet updates -----------------------------------------------------------

  bool _quiet = false;
  bool _pending = false;

  /// Runs [change] without rebuilding every screen; [flush] tells them
  /// later. The verse screen uses it while the reader pages, so a step
  /// rebuilds that screen only, not the home tabs underneath (parity guard,
  /// test/simple_full_parity_test.dart).
  void quietly(void Function() change) {
    _quiet = true;
    try {
      change();
    } finally {
      _quiet = false;
    }
    _pending = true;
  }

  /// Sends any change held back by [quietly].
  void flush() {
    if (!_pending) return;
    _pending = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (_quiet) return;
    _pending = false;
    super.notifyListeners();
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

  /// Whole calendar days from [a] to [b]. Counted on UTC dates, because two
  /// local midnights can be 23 or 25 hours apart where clocks change for
  /// daylight saving, and inDays would then drop or add a day (review M2).
  static int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  /// The local date [n] calendar days after [d] (before, when negative),
  /// at midnight. Adding a Duration of days lands an hour off on the day the
  /// clocks change (review M2).
  static DateTime _addDays(DateTime d, int n) =>
      DateTime(d.year, d.month, d.day + n);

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
