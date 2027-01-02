import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../data/verse_library.dart';
import '../state/app_state.dart';

/// What the phone says about the home screen widget.
typedef HomeWidgetStatus = ({bool canAdd, int count});

/// The app's side of the home screen widget (D117). The widget itself is
/// Android's (DailyVerseWidget.kt) and runs without the app; here the app
/// only opens the verse a tap asked for, passes on a new language or theme,
/// and offers the widget in Settings.
class HomeWidget {
  HomeWidget({required this.state, required this.library}) {
    _look = (state.language, state.themeChoice);
    state.addListener(_changed);
  }

  static const _channel = MethodChannel('in.shashwat.gita/device');

  /// Settings shows its row only where the phone can add the widget; unknown
  /// (tests, older phones) means no row.
  static final status = ValueNotifier<HomeWidgetStatus>((
    canAdd: false,
    count: 0,
  ));

  final AppState state;
  final VerseLibrary library;
  late (ContentLanguage?, ThemeChoice) _look;
  AppLifecycleListener? _life;

  /// Call once, after the binding exists. One short question to the phone
  /// each time the app comes to the front.
  void start() {
    _life = AppLifecycleListener(onResume: () => unawaited(front()));
    unawaited(front());
  }

  @visibleForTesting
  Future<void> front() async {
    try {
      final now = await _channel.invokeMapMethod<String, Object?>(
        'widgetFront',
      );
      if (now == null) return;
      status.value = (
        canAdd: now['canAdd'] == true,
        count: (now['count'] as int?) ?? 0,
      );
      final verse = now['verse'] as String?;
      // Opens like a tap on the daily reminder (D77).
      if (verse != null && library.byId(verse) != null) {
        state.openFromReminder(verse);
      }
    } catch (e) {
      debugPrint('Home screen widget: $e');
    }
  }

  void _changed() {
    final now = (state.language, state.themeChoice);
    if (now == _look) return;
    _look = now;
    if (status.value.count > 0) unawaited(_send('widgetRefresh', state));
  }

  /// Opens the phone's own "Add to home screen" box.
  static Future<void> add(AppState state) => _send('widgetAdd', state);

  static Future<void> _send(String method, AppState state) async {
    try {
      await _channel.invokeMethod<void>(method, {
        'language': state.language?.name,
        'theme': state.themeChoice.name,
      });
    } catch (e) {
      debugPrint('Home screen widget: $e');
    }
  }

  void dispose() {
    _life?.dispose();
    state.removeListener(_changed);
  }
}
