import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';
import '../data/verse_library.dart';
import '../l10n/app_localizations.dart';
import '../state/app_state.dart';

/// Daily reminder (D59). One gentle notification a day at the reader's time,
/// carrying the verse of the day itself. Every open of the app plans the
/// next week afresh: the next 3 days, then every other day (days 5 and 7),
/// then nothing. So after 3 days without opening it comes less often, and
/// after 7 it stops, until the next open starts it again. Inexact alarms
/// only: no exact-alarm permission.
///
/// Days after today on which a reminder is planned.
const reminderDays = [1, 2, 3, 5, 7];

/// Notification ids used by the reminder. Never cancel all notifications:
/// Listen's media notification shares the app.
const _firstId = 7001;

/// When the planned reminders fire, counted from [now] (local time).
List<DateTime> reminderTimes(DateTime now, int minutes) => [
  for (final d in reminderDays)
    DateTime(now.year, now.month, now.day + d, minutes ~/ 60, minutes % 60),
];

/// "7:30 AM" in English; Hindi and Bengali say the part of the day in words
/// with their own digits ("সকাল ৭:৩০", "सुबह 7:30").
String reminderTimeLabel(int minutes, ContentLanguage lang) {
  final h = minutes ~/ 60, m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  var clock = '$h12:${m.toString().padLeft(2, '0')}';
  if (lang == ContentLanguage.en) return '$clock ${h < 12 ? 'AM' : 'PM'}';
  final String part;
  if (lang == ContentLanguage.bn) {
    part = h >= 4 && h < 12
        ? 'সকাল'
        : h >= 12 && h < 16
        ? 'দুপুর'
        : h >= 16 && h < 18
        ? 'বিকেল'
        : h >= 18 && h < 20
        ? 'সন্ধ্যা'
        : 'রাত';
    const digits = '০১২৩৪৫৬৭৮৯';
    clock = clock.replaceAllMapped(
      RegExp('[0-9]'),
      (x) => digits[int.parse(x.group(0)!)],
    );
  } else {
    part = h >= 4 && h < 12
        ? 'सुबह'
        : h >= 12 && h < 16
        ? 'दोपहर'
        : h >= 16 && h < 20
        ? 'शाम'
        : 'रात';
  }
  return '$part $clock';
}

/// The content language the app shows when none is chosen: the first of
/// the phone's languages the app has, else English (Flutter's own choice of
/// locale works the same way).
ContentLanguage phoneLanguage([List<Locale>? phone]) {
  for (final l in phone ?? WidgetsBinding.instance.platformDispatcher.locales) {
    for (final c in ContentLanguage.values) {
      if (c.name == l.languageCode) return c;
    }
  }
  return ContentLanguage.en;
}

/// The phone's notification system, so tests can use a fake.
abstract class ReminderPlatform {
  /// Asks for notification permission where the phone needs it (Android 13
  /// and newer). True when notifications may be shown.
  Future<bool> requestPermission();
  Future<void> cancel(int id);
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String action,
    required String channel,
    String? payload,
  });

  /// Called with the payload (the verse id) when the reader taps a
  /// reminder or its Read button, also when the tap started the app.
  set onTap(void Function(String payload)? callback);
}

/// Does nothing: tests and platforms without notifications.
class NoReminders implements ReminderPlatform {
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String action,
    required String channel,
    String? payload,
  }) async {}
  @override
  set onTap(void Function(String payload)? callback) {}
}

/// flutter_local_notifications with inexact alarms.
class LocalReminders implements ReminderPlatform {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;
  void Function(String payload)? _onTap;

  @override
  set onTap(void Function(String payload)? callback) {
    _onTap = callback;
    // Started by a tap on a reminder: hand it over once the app is ready.
    unawaited(_init());
  }

  void _tapped(NotificationResponse r) {
    final p = r.payload;
    if (p != null && p.isNotEmpty) _onTap?.call(p);
  }

  /// When the phone's time zone was last read.
  DateTime? _zoneRead;

  /// Reads the phone's time zone again, at most once a minute, so after
  /// travel the reminders follow the new zone without a restart (review L7).
  /// Each resume re-plans the reminders, so this runs then too.
  Future<void> _readZone() async {
    final last = _zoneRead;
    if (last != null && DateTime.now().difference(last).inMinutes < 1) return;
    _zoneRead = DateTime.now();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Unknown zone name: India's, where nearly every reader is.
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    }
  }

  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    await _readZone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
      ),
      onDidReceiveNotificationResponse: _tapped,
    );
    // The tap that opened the app arrives here, not in the callback.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final r = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp == true && r != null) _tapped(r);
  }();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _android;
    if (android == null) return false;
    return await android.requestNotificationsPermission() ??
        await android.areNotificationsEnabled() ??
        false;
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String action,
    required String channel,
    String? payload,
  }) async {
    await _init();
    await _readZone();
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime(
        tz.local,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
      ),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          channel,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          color: const Color(0xFFF5A83A),
          styleInformation: BigTextStyleInformation(body),
          actions: [
            AndroidNotificationAction('read', action, showsUserInterface: true),
          ],
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }
}

/// Keeps the planned reminders in step with the settings and the reader's
/// opens: re-plans on start, on every return to the app, and when the
/// switch, the time or the language changes.
class ReminderController {
  ReminderController({
    required this.state,
    required this.library,
    required this.platform,
  }) {
    _on = state.reminderOn;
    _minutes = state.reminderMinutes;
    _lang = state.language;
    state.addListener(_changed);
  }

  final AppState state;
  final VerseLibrary library;
  final ReminderPlatform platform;
  late bool _on;
  late int _minutes;
  ContentLanguage? _lang;
  AppLifecycleListener? _life;
  Future<void> _last = Future.value();

  /// The running app's controller, for the Settings switch.
  static ReminderController? instance;

  /// Starts watching app opens (call once, after the binding exists).
  void start() {
    platform.onTap = (id) {
      if (library.byId(id) != null) state.openFromReminder(id);
    };
    _life = AppLifecycleListener(onResume: () => unawaited(sync()));
    unawaited(sync());
  }

  void _changed() {
    if (state.reminderOn == _on &&
        state.reminderMinutes == _minutes &&
        state.language == _lang) {
      return;
    }
    _on = state.reminderOn;
    _minutes = state.reminderMinutes;
    _lang = state.language;
    unawaited(sync());
  }

  /// Cancels the old plan and, when the switch is on, plans the next week
  /// from now. Runs one at a time.
  Future<void> sync() =>
      _last = _last.then((_) => _sync()).catchError((Object e) {
        // A reminder must never break the app; it simply isn't planned.
        debugPrint('Reminder not planned: $e');
      });

  Future<void> _sync() async {
    for (var i = 0; i < reminderDays.length; i++) {
      await platform.cancel(_firstId + i);
    }
    if (!state.reminderOn) return;
    // The language the app shows: the chosen one, else the phone's (M6).
    final lang = state.language ?? phoneLanguage();
    final l10n = lookupAppLocalizations(Locale(lang.name));
    final times = reminderTimes(state.now, state.reminderMinutes);
    for (var i = 0; i < times.length; i++) {
      final verse = library.today(times[i]);
      final body =
          verse.translations[lang.name]?['plain'] ??
          verse.translations['en']?['plain'] ??
          '';
      await platform.schedule(
        _firstId + i,
        times[i],
        title: '${l10n.navToday} · ${_digits(verse.id, lang)}',
        body: body,
        action: l10n.reminderAction,
        channel: l10n.reminderLabel,
        payload: verse.id,
      );
    }
  }

  static String _digits(String s, ContentLanguage lang) {
    if (lang != ContentLanguage.bn) return s;
    const d = '০১২৩৪৫৬৭৮৯';
    return s.replaceAllMapped(
      RegExp('[0-9]'),
      (x) => d[int.parse(x.group(0)!)],
    );
  }

  void dispose() {
    _life?.dispose();
    state.removeListener(_changed);
  }
}
