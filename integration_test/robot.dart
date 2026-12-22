// The robot (D53): taps every reachable button and menu of the app, follows
// each one, and reports what went wrong. Shared so the same walk runs on an
// Android emulator (integration_test/robot_test.dart, by the "Emulator test"
// workflow) and on the computer as a plain widget test (test/robot_test.dart,
// tag "robot"), which is quick for checking the robot itself.
//
// For each start (Simple and Full view, in English, Hindi and Bengali) it
// starts the app fresh, finds every tappable thing on the screen (scrolling
// down to see all of it), taps each one and looks at what happens:
// - a new screen or sheet: screenshot it the first time it is seen, explore
//   it the same way, then go back with its back arrow (or the phone's Back)
//   and check that this really returns to where it came from;
// - same screen: carry on (a star, a chip, Previous or Next).
// A button that changes the view or the language is followed once (checked
// and screenshotted) but not explored further: another start covers it.
//
// It records, and fails on:
// - crash: any Flutter error, including text overflowing its box;
// - dead end: Back does not return to the screen the robot came from;
// - no bar: a Full view reading screen without the Verse of the day / Read /
//   Feelings bar (D52; Settings and About the texts keep their own frame);
// - stuck: a button the robot found but could not reach to tap;
// - does nothing: a tap that changes nothing at all on the screen or in
//   the saved state (19 Dec 2026: "Read the full passage" looked dead);
// - Back closes the app: the phone's Back on any screen but the home
//   screen would leave the app (19 Dec 2026: Back from Chapters closed it).
//   Read from what the app tells Android (SystemNavigator), so it is the
//   real phone's answer on the emulator; on every screen, pushed or tab,
//   the robot then presses the phone's Back and checks where it lands.
// Warnings (listed, never fail): a pushed screen with no back arrow on it,
// a tappable thing with no label for screen readers, a screen whose
// animation never stops.

import 'package:flutter/rendering.dart';


import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/l10n/app_localizations.dart';
import 'package:shashwat/screens/about_texts_screen.dart';
import 'package:shashwat/screens/privacy_screen.dart';
import 'package:shashwat/screens/advanced_screen.dart';
import 'package:shashwat/screens/feelings_screen.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/settings_screen.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/screens/welcome_screen.dart';
import 'package:shashwat/state/app_state.dart';

typedef Shoot = Future<void> Function(WidgetTester tester, String name);
typedef Prepare = Future<void> Function(WidgetTester tester);

/// Full view screens that keep their own frame without the bottom bar: D52
/// puts the bar on every Full *reading* screen; Settings and About the
/// texts are not reading screens. Anything else without the bar fails.
const noBarByDesign = <String>{
  'SettingsScreen',
  'AdvancedScreen',
  'AboutTextsScreen',
  'PrivacyScreen',
};

/// Set with --dart-define=ROBOT_GATE=true to make problems fail the test.
/// Off while the robot is being stabilised: problems are printed only, so a
/// run stays green and nobody gets a failure email (Nabarun, 11 Dec 2026).
const robotGate = bool.fromEnvironment('ROBOT_GATE');

/// Most taps per start, so a runaway walk ends instead of timing out.
const _maxTapsPerStart = int.fromEnvironment(
  'ROBOT_MAX_TAPS',
  defaultValue: 600,
);

/// How many screens down the robot scrolls to find buttons on one screen.
const _maxScrolls = 6;

/// Most buttons tried on one screen (long lists: the first ones are enough
/// to prove the kind of row works).
const _maxActionsPerScreen = 30;

class _Action {
  _Action(this.pass, this.label, this.nth);

  /// How many scroll steps down from the top it was found at.
  final int pass;
  final String label;

  /// Which one of the buttons with this label in that scroll step.
  final int nth;

  String get key => '$pass|$label|$nth';

  @override
  String toString() => label;
}

class _Screen {
  _Screen(this.sig, this.route, this.state);
  final String sig;
  final Route<dynamic>? route;
  final AppState state;
}

/// Findings, one per kind, screen and detail (the first path that hit it).
class _Findings extends Iterable<Finding> {
  final _list = <Finding>[];
  final _keys = <String>{};

  void add(Finding f) {
    final screen = f.where.split(' via ').first;
    if (_keys.add('${f.kind}|$screen|${f.detail}')) _list.add(f);
  }

  @override
  Iterator<Finding> get iterator => _list.iterator;
}

class Finding {
  Finding(this.kind, this.where, this.detail, {this.fails = true});
  final String kind;
  final String where;
  final String detail;
  final bool fails;

  @override
  String toString() => '${fails ? 'FAIL' : 'warn'} $kind | $where | $detail';
}

void defineRobot({
  required Future<VerseLibrary> Function() library,
  required Shoot shoot,
  Prepare? prepare,
  List<String> modes = const ['simple', 'full'],
  List<String> languages = const ['en', 'hi', 'bn'],
  Map<String, Object> extraPrefs = const {},
}) {
  for (final mode in modes) {
    for (final lang in languages) {
      final tag = '$mode-$lang';
      testWidgets('robot $tag', (tester) async {
        final robot = _Robot(
          tester: tester,
          tag: tag,
          prefs: {
            'first_launch': '2026-12-07',
            'mode': mode,
            'language': lang,
            'theme': lang == 'hi' ? 'dark' : 'light',
            // A verse inside a passage, not its first (the "Read the full
            // passage" link shows), and opened today already, so Simple
            // view starts on it (D76).
            'last_verse': '1.32',
            'simple_day': '2026-12-13',
            'reveal_all': true,
            'active_days': ['2026-12-07', '2026-12-08', '2026-12-10'],
            'favourites': ['2.47'],
            'swipe_hint_seen': true,
            'hints_seen': ['language', 'textSize'],
            ...extraPrefs,
          },
          library: await library(),
          shoot: shoot,
        );
        if (prepare != null) await prepare(tester);
        await robot.run();
        robot.report();
        if (robotGate) {
          expect(
            robot.findings.where((f) => f.fails).map((f) => '$f').toList(),
            isEmpty,
            reason: 'The robot found problems',
          );
        }
      }, timeout: const Timeout(Duration(minutes: 40)));
    }
  }
}

class _Robot {
  _Robot({
    required this.tester,
    required this.tag,
    required this.prefs,
    required this.library,
    required this.shoot,
  });

  final WidgetTester tester;
  final String tag;
  final Map<String, Object> prefs;
  final VerseLibrary library;
  final Shoot shoot;

  final findings = _Findings();
  final _seen = <String>{};
  final _shot = <String>{};
  final _noSettle = <String>{};
  final _unlabelled = <String>{};
  late AppState _state;
  String? _mode;
  String? _lang;
  int _taps = 0;
  int _restarts = 0;

  /// What the app last told Android about the phone's Back: true when the
  /// app handles it (a screen to go back to), false when Android should
  /// close the app. Null until the app says anything.
  bool? _frameworkBack;

  /// The start screen's signature: the one screen where Back may leave.
  String? _home;
  final _clock = Stopwatch();

  // Start and settle --------------------------------------------------------

  Future<void> _start() async {
    _restarts++;
    SharedPreferences.setMockInitialValues(Map.of(prefs));
    _state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    await tester.pumpWidget(const SizedBox());
    _spyOnBack();
    // The app only tells Android about Back once it is running (on the
    // computer there is no lifecycle until one is sent).
    if (tester.binding.lifecycleState == null) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
    _frameworkBack = null;
    await tester.pumpWidget(ShashwatApp(state: _state, library: library));
    await _settle('start');
    _takeErrors('start');
  }

  /// Waits for animations to end; some screens animate for ever (a pulse,
  /// a loading line), so give up after a few seconds and note it once.
  Future<void> _settle(String where) async {
    try {
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 6),
      );
    } on FlutterError {
      await tester.pump(const Duration(milliseconds: 500));
      if (_noSettle.add(_screenName())) {
        findings.add(
          Finding(
            'never settles',
            where,
            'an animation keeps running on ${_screenName()}',
            fails: false,
          ),
        );
      }
    }
  }

  void _takeErrors(String where) {
    for (var i = 0; i < 20; i++) {
      final e = tester.takeException();
      if (e == null) return;
      final text = '$e'.split('\n').take(4).join(' ').trim();
      findings.add(Finding('crash', where, text));
    }
  }

  // Where we are ------------------------------------------------------------

  static const _screenTypes = <Type>[
    WelcomeScreen,
    SimpleHome,
    FullHome,
    TodayTab,
    ReadTab,
    FeelingsScreen,
    ChapterScreen,
    FavouritesScreen,
    VerseScreen,
    SettingsScreen,
    AdvancedScreen,
    AboutTextsScreen,
    PrivacyScreen,
  ];

  /// The routes that hold a known screen or a sheet, on stage now.
  List<Element> _screenElements() => [
    for (final t in _screenTypes) ...find.byType(t).evaluate(),
    ...find.byType(BottomSheet).evaluate(),
    ...find.byType(Dialog).evaluate(),
  ];

  Route<dynamic>? _topRoute() {
    Route<dynamic>? top;
    for (final e in _screenElements()) {
      final r = ModalRoute.of(e);
      if (r != null && r.isCurrent) top = r;
    }
    return top;
  }

  /// The screen names on the top route, e.g. "FullHome>ReadTab".
  String _screenName() {
    final top = _topRoute();
    final names = <String>[];
    for (final e in _screenElements()) {
      if (ModalRoute.of(e) == top) names.add(e.widget.runtimeType.toString());
    }
    if (names.isEmpty) return 'unknown';
    return names.toSet().join('>');
  }

  _Screen _here() => _Screen(
    '${_state.mode?.name}/${_state.language?.name}/${_screenName()}',
    _topRoute(),
    _state,
  );

  // The phone's Back ----------------------------------------------------------

  /// Notes what the app tells Android about Back, and passes every message
  /// on unchanged, so the phone still gets it.
  void _spyOnBack() {
    final messenger = tester.binding.defaultBinaryMessenger;
    const codec = JSONMethodCodec();
    messenger.setMockMessageHandler(SystemChannels.platform.name, (
      message,
    ) async {
      if (message != null) {
        try {
          final call = codec.decodeMethodCall(message);
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            _frameworkBack = call.arguments as bool?;
          }
        } catch (_) {}
      }
      return messenger.delegate.send(SystemChannels.platform.name, message);
    });
  }

  /// True when the phone's Back here would close the app: what the app
  /// last told Android, or, if it said nothing, what the navigator says.
  bool _backLeavesApp() {
    final said = _frameworkBack;
    if (said != null) return !said;
    final navs = find.byType(Navigator).evaluate();
    if (navs.isEmpty) return true;
    final nav = (navs.first as StatefulElement).state as NavigatorState;
    return !nav.canPop();
  }

  // Did the tap do anything -------------------------------------------------

  /// Everything a reader could notice: the screen, the route, the text and
  /// icons on screen, and what the app keeps (saved or in memory).
  Future<String> _fingerprint() async {
    final top = _topRoute();
    final parts = <String>[
      _here().sig,
      '${identityHashCode(top)}',
      '${_state.lastVerseId}|${_state.simpleScope}|${_state.continueFrom}',
    ];
    // All text on this screen, scrolled out of sight too (a note that
    // appears under a switch counts).
    for (final e in find.byType(RichText, skipOffstage: false).evaluate()) {
      if (top != null && ModalRoute.of(e) != top) continue;
      parts.add((e.widget as RichText).text.toPlainText());
    }
    for (final e in find.byType(Icon).evaluate()) {
      if (top != null && ModalRoute.of(e) != top) continue;
      final box = e.renderObject;
      if (box is! RenderBox || !box.hasSize || !box.attached) continue;
      if (!_onScreen(e)) continue;
      parts.add('icon:${(e.widget as Icon).icon?.codePoint}');
    }
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().toList()..sort();
    for (final k in keys) {
      parts.add('$k=${prefs.get(k)}');
    }
    return parts.join('\u0001');
  }

  /// Actions whose control said it was already selected or checked.
  final _chosen = <String>{};

  void _noteChosen(_Action a) {
    final match = _labelled()
        .where((x) => x.$1 == a.label && x.$2 == a.nth)
        .map((x) => x.$3)
        .firstOrNull;
    if (match == null) return;
    try {
      final data = tester
          .getSemantics(find.byElementPredicate((e) => e == match))
          .getSemanticsData();
      // ignore: deprecated_member_use
      if (data.hasFlag(SemanticsFlag.isSelected) ||
          // ignore: deprecated_member_use
          data.hasFlag(SemanticsFlag.isChecked)) {
        _chosen.add(a.key);
      }
    } catch (_) {}
  }

  /// Taps that are allowed to change nothing in a robot run: Listen has no
  /// audio here (the app runs without a player).
  bool _mayDoNothing(_Action a) {
    final ctx = find.byType(Scaffold).evaluate().first;
    if (a.label.contains(AppLocalizations.of(ctx).listen)) return true;
    // A choice already chosen (the language in use, the theme set).
    if (_chosen.contains(a.key)) return true;
    // The tab already open.
    final bars = find.byType(NavigationBar).evaluate();
    if (bars.isNotEmpty) {
      final bar = bars.first.widget as NavigationBar;
      final tab = MaterialLocalizations.of(ctx).tabLabel(
        tabIndex: bar.selectedIndex + 1,
        tabCount: bar.destinations.length,
      );
      if (a.label.contains(tab)) return true;
    }
    return false;
  }

  // Finding buttons ---------------------------------------------------------

  /// The biggest vertical scroller on stage, if any.
  Finder? _mainScroller() {
    Element? best;
    double area = 0;
    final top = _topRoute();
    for (final e in find.byType(Scrollable).evaluate()) {
      final s = e.widget as Scrollable;
      if (axisDirectionToAxis(s.axisDirection) != Axis.vertical) continue;
      if (top != null && ModalRoute.of(e) != top) continue;
      final box = e.renderObject;
      if (box is! RenderBox || !box.hasSize || !box.attached) continue;
      final centre = box.localToGlobal(box.size.center(Offset.zero));
      if (!_hits(box, centre)) continue;
      final a = box.size.width * box.size.height;
      if (a > area) {
        area = a;
        best = e;
      }
    }
    if (best == null) return null;
    final target = best;
    return find.byElementPredicate((e) => e == target);
  }

  Future<bool> _scrollDown() async {
    final s = _mainScroller();
    if (const bool.fromEnvironment('ROBOT_DEBUG')) {
      // ignore: avoid_print
      print('ROBOT $tag scroll ${_screenName()} scroller=${s != null}');
    }
    if (s == null) return false;
    final state = tester.state<ScrollableState>(s);
    final before = state.position.pixels;
    if (const bool.fromEnvironment('ROBOT_DEBUG')) {
      // ignore: avoid_print
      print(
        'ROBOT $tag   at $before of ${state.position.maxScrollExtent} '
        'size ${tester.getSize(s)} ${state.widget.key} ${state.context.widget.runtimeType}',
      );
    }
    if (before >= state.position.maxScrollExtent - 1) return false;
    // Moved directly: a finger drag can start on a row that takes the
    // gesture itself (a swipe), and the robot only needs to see further.
    final h = tester.getSize(s).height;
    state.position.jumpTo(
      (before + h * 0.6).clamp(0.0, state.position.maxScrollExtent),
    );
    await _settle('scroll');
    return state.position.pixels > before + 1;
  }

  Future<void> _scrollTop() async {
    final s = _mainScroller();
    if (s == null) return;
    final state = tester.state<ScrollableState>(s);
    if (state.position.pixels <= 0) return;
    state.position.jumpTo(0);
    await _settle('scroll to top');
  }

  static final _space = RegExp(r'\s+');

  /// What a screen reader says for the button, else its text or icon.
  String _labelOf(Element e) {
    try {
      final node = tester.getSemantics(find.byElementPredicate((x) => x == e));
      final said = [node.label, node.tooltip, node.value]
          .where((p) => p.trim().isNotEmpty)
          .join(' ')
          .replaceAll(_space, ' ')
          .trim();
      if (said.isNotEmpty) {
        return said.length > 48 ? said.substring(0, 48) : said;
      }
    } catch (_) {}
    return _widgetLabel(e);
  }

  String _widgetLabel(Element e) {
    final parts = <String>[];
    void visit(Element c) {
      final w = c.widget;
      if (w is Tooltip && w.message != null) parts.add(w.message!);
      if (w is Text) {
        parts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
      } else if (w is RichText) {
        parts.add(w.text.toPlainText());
      } else if (w is Icon && w.icon != null) {
        parts.add('icon:${w.icon!.codePoint.toRadixString(16)}');
        return; // its glyph is not a label
      }
      if (w is Semantics && w.properties.label != null) {
        parts.add(w.properties.label!);
      }
      if (parts.length < 4) c.visitChildElements(visit);
    }

    // A tooltip or a semantics label wrapped around the button.
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is Tooltip && w.message != null) {
        parts.add(w.message!);
        return false;
      }
      if (w is Semantics && (w.properties.label ?? '').isNotEmpty) {
        parts.add(w.properties.label!);
        return false;
      }
      return a.widget is! InkResponse && parts.isEmpty && _depth(a, e) < 4;
    });
    e.visitChildElements(visit);
    final text = parts
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .join(' ')
        .replaceAll(_space, ' ')
        .trim();
    return text.length > 48 ? text.substring(0, 48) : text;
  }

  int _depth(Element a, Element e) {
    var d = 0;
    e.visitAncestorElements((x) {
      d++;
      return x != a;
    });
    return d;
  }

  bool _hasInkAncestor(Element e, int levels) {
    var found = false;
    var n = 0;
    e.visitAncestorElements((a) {
      if (a.widget is InkResponse) found = true;
      return !found && ++n < levels;
    });
    return found;
  }

  /// Tappable things built on the top route now, in screen order.
  List<Element> _tappables() {
    final top = _topRoute();
    final out = <Element>[];
    for (final e in find.byWidgetPredicate((w) {
      if (w is InkResponse) return w.onTap != null;
      if (w is GestureDetector) return w.onTap != null;
      if (w is Switch) return w.onChanged != null;
      return false;
    }).evaluate()) {
      if (top != null && ModalRoute.of(e) != top) continue;
      if (e.widget is GestureDetector && _hasInkAncestor(e, 14)) continue;
      // A switch inside its own row (SwitchListTile) is the row's control.
      if (e.widget is Switch && _hasInkAncestor(e, 14)) continue;
      // Switches draw their own ink; skip the inner one.
      if (e.widget is InkResponse) {
        var inSwitch = false;
        e.visitAncestorElements((a) {
          inSwitch = a.widget is Switch;
          return !inSwitch && a.widget is! Scaffold;
        });
        if (inSwitch) continue;
      }
      final box = e.renderObject;
      if (box is! RenderBox || !box.hasSize || box.size.isEmpty) continue;
      out.add(e);
    }
    Offset pos(Element e) =>
        (e.renderObject! as RenderBox).localToGlobal(Offset.zero);
    out.sort((a, b) {
      final pa = pos(a), pb = pos(b);
      final dy = pa.dy.compareTo(pb.dy);
      return dy != 0 ? dy : pa.dx.compareTo(pb.dx);
    });
    return out;
  }

  /// Visible part of the screen (inside the window).
  bool _onScreen(Element e) {
    final box = e.renderObject! as RenderBox;
    final r = box.localToGlobal(Offset.zero) & box.size;
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    final c = r.center;
    if (c.dx < 0 || c.dy < 0 || c.dx > size.width || c.dy > size.height) {
      return false;
    }
    return _hits(box, c);
  }

  /// True if a tap at [at] reaches [box] (not hidden behind another tab,
  /// a sheet or the bottom bar).
  bool _hits(RenderBox box, Offset at) {
    final result = HitTestResult();
    tester.binding.hitTestInView(result, at, tester.view.viewId);
    return result.path.any((entry) => entry.target == box);
  }

  Rect _rectOf(Element e) {
    final box = e.renderObject! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Labels with an occurrence number, for the elements on screen now.
  List<(String, int, Element)> _labelled() {
    final counts = <String, int>{};
    final out = <(String, int, Element)>[];
    for (final e in _tappables()) {
      if (!_onScreen(e)) continue;
      var label = _labelOf(e);
      if (label.isEmpty) {
        label = '(no label) ${e.widget.runtimeType}';
        if (_unlabelled.add('${_screenName()} $label')) {
          findings.add(
            Finding(
              'no label',
              _screenName(),
              'a tappable ${e.widget.runtimeType} has no text or tooltip',
              fails: false,
            ),
          );
        }
      }
      // One control drawn as several tappable layers (a switch row: the
      // row, the switch, its knob) is one button.
      final r = _rectOf(e);
      if (out.any((x) => x.$1 == label && _rectOf(x.$3).overlaps(r))) {
        continue;
      }
      final n = counts[label] = (counts[label] ?? -1) + 1;
      out.add((label, n, e));
    }
    return out;
  }

  /// Every button on this screen, scrolling down to find them all.
  Future<List<_Action>> _actions() async {
    final out = <_Action>[];
    final keys = <String>{};
    await _scrollTop();
    for (var pass = 0; pass <= _maxScrolls; pass++) {
      for (final (label, n, _) in _labelled()) {
        // A button seen in an earlier step is the same button.
        final id = '$label|$n';
        if (keys.add(id)) out.add(_Action(pass, label, n));
      }
      if (pass == _maxScrolls || !await _scrollDown()) break;
    }
    await _scrollTop();
    return out.take(_maxActionsPerScreen).toList();
  }

  bool _skip(_Action a) {
    // Back arrows are checked on the way back from each screen.
    if (a.label.contains(_backLabel)) return true;
    // Helpline buttons open the phone dialler or the browser: the app goes
    // to the background and a run on a phone stops there.
    final ctx = find.byType(Scaffold).evaluate().first;
    final l10n = AppLocalizations.of(ctx);
    if (a.label.contains(l10n.findHelpline)) return true;
    if (a.label.startsWith(l10n.callNumber('').trim())) return true;
    // Starting Listen only reaches the network; the robot has no audio.
    return false;
  }

  String get _backLabel {
    final ctx = find.byType(Scaffold).evaluate().first;
    return MaterialLocalizations.of(ctx).backButtonTooltip;
  }

  /// Scrolls to [a] and taps it. False if it is not there any more.
  Future<bool> _tap(_Action a) async {
    await _scrollTop();
    for (var i = 0; i < a.pass; i++) {
      if (!await _scrollDown()) break;
    }
    for (var tries = 0; tries < 2; tries++) {
      final match = _labelled()
          .where((x) => x.$1 == a.label && x.$2 == a.nth)
          .map((x) => x.$3)
          .firstOrNull;
      if (match != null) {
        final f = find.byElementPredicate((e) => e == match);
        await tester.ensureVisible(f);
        await _settle('ensure visible');
        final hit = find.byElementPredicate((e) => e == match).hitTestable();
        if (hit.evaluate().isEmpty) {
          findings.add(
            Finding(
              'stuck',
              _screenName(),
              '"${a.label}" is covered or off screen and cannot be tapped',
            ),
          );
          return false;
        }
        await tester.tap(hit, warnIfMissed: false);
        _taps++;
        return true;
      }
      if (!await _scrollDown()) break;
    }
    return false;
  }

  // The walk ----------------------------------------------------------------

  Future<void> run() async {
    _clock.start();
    final semantics = tester.ensureSemantics();
    try {
      await _start();
      _mode = _state.mode?.name;
      _lang = _state.language?.name;
      _home = _here().sig;
      await _visit(<_Action>[], 0);
    } finally {
      // Leave a blank screen so the next start begins clean.
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    }
  }

  Future<void> _restore(List<_Action> path) async {
    await _start();
    for (final a in path) {
      if (!await _tap(a)) {
        findings.add(
          Finding(
            'replay',
            _screenName(),
            'could not repeat the path ${path.join(' > ')}',
            fails: false,
          ),
        );
        return;
      }
      await _settle('replay');
      _takeErrors('replay ${path.join(' > ')}');
    }
  }

  Future<void> _check(_Screen s, List<_Action> path) async {
    final where = '${s.sig} via ${path.isEmpty ? 'start' : path.join(' > ')}';
    final name = _screenName();
    final modal = name.contains('BottomSheet') || name.contains('Dialog');
    if (s.state.mode?.name == 'full' && !name.contains('Welcome') && !modal) {
      final bar = find.byType(NavigationBar).hitTestable();
      if (bar.evaluate().isEmpty) {
        if (noBarByDesign.contains(name)) return _shoot(s);
        findings.add(
          Finding(
            'no bar',
            where,
            'Full view screen $name has no Today / Read / Feelings bar',
          ),
        );
      }
    }
    await _shoot(s);
  }

  Future<void> _shoot(_Screen s) async {
    if (_shot.add(s.sig)) {
      final name =
          '$tag-${_shot.length.toString().padLeft(2, '0')}-'
          '${s.sig.split('/').last.replaceAll('>', '-')}';
      await shoot(tester, name);
    }
  }

  Future<void> _visit(List<_Action> path, int depth) async {
    final here = _here();
    await _check(here, path);
    if (!_seen.add(here.sig)) return;
    final other =
        here.state.mode?.name != _mode || here.state.language?.name != _lang;
    if (other) return;
    final actions = await _actions();
    if (const bool.fromEnvironment('ROBOT_DEBUG')) {
      // ignore: avoid_print
      print('ROBOT $tag ${here.sig}: ${actions.map((a) => a.key).join(' ; ')}');
    }
    for (final a in actions) {
      if (_taps >= _maxTapsPerStart) return;
      if (_skip(a)) continue;
      // Make sure we are still here (an earlier tap may have moved on).
      if (_here().sig != here.sig) await _restore(path);
      if (_here().sig != here.sig) return;
      final before = _here();
      final printBefore = await _fingerprint();
      _noteChosen(a);
      if (!await _tap(a)) {
        // An earlier tap changed this screen (a path switch, a star):
        // start again along the same path and try once more.
        await _restore(path);
        if (_here().sig != here.sig || !await _tap(a)) {
          findings.add(
            Finding(
              'not found',
              '${here.sig} via ${path.isEmpty ? 'start' : path.join(' > ')}',
              '"${a.label}" was there at first but could not be found again',
              fails: false,
            ),
          );
          continue;
        }
      }
      await _settle('tap');
      _takeErrors('${here.sig}: tapped "${a.label}"');
      final after = _here();
      final next = [...path, a];
      if (const bool.fromEnvironment('ROBOT_DEBUG')) {
        // ignore: avoid_print
        print(
          'ROBOT $tag tap "${a.label}" on ${before.sig} -> ${after.sig} routes ${identityHashCode(before.route)} -> ${identityHashCode(after.route)} first=${after.route?.isFirst} beforeActive=${before.route?.isActive}',
        );
      }
      if (after.sig == before.sig && after.route == before.route) {
        if (await _fingerprint() == printBefore && !_mayDoNothing(a)) {
          findings.add(
            Finding(
              'does nothing',
              '${here.sig} via ${path.isEmpty ? 'start' : path.join(' > ')}',
              'tapping "${a.label}" changed nothing on screen or in the app',
            ),
          );
        }
        continue;
      }
      // A new screen on top of this one (this one still under it). A
      // screen that replaced this one (Next running into the next chapter)
      // is looked at like a tab.
      final pushed =
          after.route != before.route &&
          after.route != null &&
          !(after.route!.isFirst) &&
          (before.route?.isActive ?? false);
      final changed =
          after.state.mode?.name != _mode ||
          after.state.language?.name != _lang;
      if (pushed && !changed) {
        await _visit(next, depth + 1);
        await _goBack(before, after, next);
      } else {
        // A tab, the view or the language changed: look, then restore.
        await _visit(next, depth + 1);
        if (!changed && after.sig != _home && (after.route?.isFirst ?? false)) {
          await _phoneBackFromTab(after, next);
        }
        await _restore(path);
      }
    }
  }

  /// Leaves the screen [after] (reached from [before]) with the phone's
  /// Back, the way most readers do, and checks it lands back on [before]
  /// and never closes the app. A pushed screen should also show a back
  /// arrow (or a close button for a sheet).
  Future<void> _goBack(
    _Screen before,
    _Screen after,
    List<_Action> path,
  ) async {
    // A deeper visit may have left us elsewhere; get back to [after] first.
    if (_here().sig != after.sig) await _restore(path);
    final where = '${after.sig} via ${path.join(' > ')}';
    final back = find.byType(BackButton).hitTestable();
    final close = find.byType(CloseButton).hitTestable();
    final isSheet = _screenName().contains('BottomSheet');
    if (back.evaluate().isEmpty && close.evaluate().isEmpty && !isSheet) {
      findings.add(
        Finding(
          'no back arrow',
          where,
          'pushed screen has no back arrow; only the phone Back leaves it',
          fails: false,
        ),
      );
    }
    await _pump();
    if (_backLeavesApp()) {
      findings.add(
        Finding(
          'Back closes the app',
          where,
          'the phone Back here would close the app, not go back to '
              '${before.sig}',
        ),
      );
      // Leave the way the back arrow does, so the walk can carry on.
      if (back.evaluate().isNotEmpty) {
        await tester.tap(back.first);
      } else if (close.evaluate().isNotEmpty) {
        await tester.tap(close.first);
      }
    } else {
      await _phoneBack();
    }
    await _settle('back');
    _takeErrors('back from $where');
    final now = _here();
    if (now.sig != before.sig) {
      findings.add(
        Finding(
          'dead end',
          where,
          'Back went to ${now.sig}, not back to ${before.sig}',
        ),
      );
      await _restore(path.sublist(0, path.length - 1));
    }
  }

  /// A tab other than the home one (Full view's Read or Feelings): the
  /// phone's Back should bring the reader to the home tab, not close the
  /// app.
  Future<void> _phoneBackFromTab(_Screen tab, List<_Action> path) async {
    if (_here().sig != tab.sig) await _restore(path);
    if (_here().sig != tab.sig) return;
    final where = '${tab.sig} via ${path.join(' > ')}';
    await _pump();
    if (_backLeavesApp()) {
      findings.add(
        Finding(
          'Back closes the app',
          where,
          'the phone Back here would close the app, not go to $_home',
        ),
      );
      return;
    }
    await _phoneBack();
    await _settle('back');
    _takeErrors('back from $where');
    final now = _here().sig;
    if (now != _home) {
      findings.add(
        Finding('dead end', where, 'Back went to $now, not to $_home'),
      );
    }
  }

  /// The phone's Back as the app gets it, without the last step where an
  /// unhandled Back closes the app (that would end the run on a phone).
  Future<void> _phoneBack() async {
    final navs = find.byType(Navigator).evaluate();
    if (navs.isEmpty) return;
    final nav = (navs.first as StatefulElement).state as NavigatorState;
    await nav.maybePop();
  }

  /// Lets the app finish telling Android about Back (it does so after a
  /// frame).
  Future<void> _pump() async {
    await tester.pump();
    await tester.pump();
  }

  void report() {
    final fails = findings.where((f) => f.fails).length;
    // ignore: avoid_print
    print(
      'ROBOT $tag: ${_seen.length} screens, $_taps taps, $_restarts starts, '
      '${_clock.elapsed.inSeconds} s, $fails problems, '
      '${findings.length - fails} warnings',
    );
    // ignore: avoid_print
    print('ROBOT $tag screens: ${(_seen.toList()..sort()).join(', ')}');
    for (final f in findings) {
      // ignore: avoid_print
      print('ROBOT $tag $f');
    }
    // ignore: avoid_print
    print('ROBOT $tag RESULT ${fails == 0 ? 'PASS' : 'FAIL'}');
  }
}
