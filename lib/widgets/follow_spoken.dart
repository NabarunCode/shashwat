import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../audio/word_times.dart';
import 'swipe_effect.dart';

/// Keeps the word Listen is reading on the screen (D100, 24 Dec 2026): once
/// the voice is past the middle of the page, the page moves up with it, about
/// a line at a time, each move starting and ending softly (Nabarun, 25 Dec:
/// the first version moved a third of the page at once and felt jerky). It
/// stops as soon as the end of the meaning is in view.
///
/// The reader's hand always wins. Nothing moves while a finger is on the
/// page, and after a scroll by hand the page stays where the reader put it
/// until the word being read is on the screen again, the next meaning
/// starts, or they resume or start Listen.
///
/// Costs nothing until a word lights up; then a few sums per word, and a
/// plain scroll when it is time to move. Wraps one verse page's scroll view,
/// which holds the [controller]; its [SpokenText] reports each word.
class FollowSpoken extends StatefulWidget {
  const FollowSpoken({
    super.key,
    required this.controller,
    required this.child,
    this.rest = restAt,
    this.time = lineMove,
  });

  /// Where the line being read stays, and how long a move of a line takes:
  /// the whole-screen picture's few lines need both earlier and quicker
  /// (D123).
  final double rest;
  final Duration time;

  final ScrollController controller;
  final Widget child;

  /// How long a move of about a line takes.
  static const lineMove = Duration(milliseconds: 1400);

  /// How long a longer move takes: back to the word from far away.
  static const farMove = Duration(milliseconds: 1400);

  /// Where the line being read stays, as a part of the page's height: past
  /// this, the page moves.
  static const restAt = 0.55;

  /// Rest after the last scroll by hand before the page may move again.
  static const handRest = Duration(seconds: 2);

  /// The follower around [context], if any. Never rebuilds the caller.
  static FollowSpokenState? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_FollowScope>()?.state;

  @override
  State<FollowSpoken> createState() => FollowSpokenState();
}

class FollowSpokenState extends State<FollowSpoken> {
  ListenController? _listen;

  /// Listen was playing, not paused, when last looked at.
  bool _running = false;

  /// The reader scrolled by hand: leave the page alone until the word being
  /// read is on the screen again.
  bool _byHand = false;
  Timer? _rest;
  int _fingers = 0;

  /// The word lit now: the text it is in, and its place there.
  BuildContext? _text;
  Rect? _word;

  /// A word was lit when last looked at.
  bool _reading = false;

  /// Whether the meaning on this page shows a word; kept while the meaning
  /// is scrolled so far away that the list has let go of it.
  bool Function(SpokenWord)? _shows;

  /// The move under way.
  _Drift? _drift;
  bool _queued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final listen = ListenScope.read(context);
    if (listen == _listen) return;
    _unhook();
    _listen = listen;
    _running = listen != null && _isRunning(listen);
    listen?.addListener(_onListen);
    listen?.spokenWord.addListener(_onWord);
  }

  void _unhook() {
    _listen?.removeListener(_onListen);
    _listen?.spokenWord.removeListener(_onWord);
  }

  @override
  void dispose() {
    _unhook();
    _rest?.cancel();
    super.dispose();
  }

  static bool _isRunning(ListenController l) =>
      l.status == ListenStatus.playing && !l.paused;

  /// Starting Listen, or resuming it, asks to follow again.
  void _onListen() {
    final running = _isRunning(_listen!);
    if (running && !_running) {
      _byHand = false;
      _rest?.cancel();
      _rest = null;
      _look();
    }
    _running = running;
  }

  void _onWord() {
    final word = _listen!.spokenWord.value;
    final starts = word != null && !_reading;
    _reading = word != null;
    if (word == null) {
      _text = null;
      _word = null;
    } else if (_shows?.call(word) ?? false) {
      // A meaning starts: the reader may have scrolled down to the Sanskrit
      // while it was recited.
      if (starts) _byHand = false;
      _look();
    }
  }

  /// The meaning on this page, and which words it shows.
  void attach(bool Function(SpokenWord) shows) => _shows = shows;

  /// The word lit is at [word] in [text] (from [SpokenText], as it is laid
  /// out).
  void report(BuildContext text, Rect word) {
    _text = text;
    _word = word;
    _look();
  }

  /// Checks the word's place once this frame is laid out.
  void _look() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) _follow();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _follow() {
    if (_fingers > 0 || _rest != null) return;
    if (_listen?.spokenWord.value == null) return;
    if (widget.controller.positions.length != 1) return;
    final p = widget.controller.position;
    if (!p.hasContentDimensions || !p.hasPixels) return;
    final text = _text;
    final word = _word;
    final box = text != null && text.mounted
        ? text.findRenderObject() as RenderBox?
        : null;
    if (box == null || word == null || !box.attached) {
      // Scrolled so far below the meaning that the list let go of it: go
      // back up, and the word reports itself as it comes into view.
      if (!_byHand) _move(p, p.minScrollExtent, FollowSpoken.farMove);
      return;
    }
    final top = RenderAbstractViewport.of(box)
        .getOffsetToReveal(box, 0, rect: word)
        .offset;
    final view = p.viewportDimension;
    final line = word.height;
    // Room kept under the word: two lines, less on a small screen with big
    // text. The last few pixels are faded, so never none.
    final room = math.min(line * 2, view * 0.3);
    if (_byHand) {
      final from = top - p.pixels;
      if (from < 0 || from + line > view) return;
      _byHand = false;
    }
    // Judged from where a move under way will rest, not from midway.
    final at = _drift?.goal ?? p.pixels;
    // Where the meaning's last line stands at the bottom of the page. Near
    // the end there is less left to show, so less room is needed.
    final end = RenderAbstractViewport.of(box).getOffsetToReveal(box, 1).offset;
    final left = math.max(0.0, end + view - (top + line));
    final need = math.min(room, left + room / 5);
    if (top < at || top + line > at + view - need) {
      // Out of sight, or about to be: bring it to its place.
      final above = math.min(view * 0.3, math.max(0.0, (view - line) / 2));
      _move(p, top - above, widget.time);
      return;
    }
    // In sight: along with the voice, never more than a line and a half at a
    // time, and no further than the end of the meaning needs. Less than half
    // a line is only words of one line differing in height.
    final to = math.min(
      math.min(top - view * widget.rest, end + room / 2),
      at + line * 1.5,
    );
    if (to - at > line / 2) _move(p, to, widget.time);
  }

  void _move(ScrollPosition p, double to, Duration time) {
    // Whole screen pixels, so the lines of text keep their shape on the way.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final goal =
        (to.clamp(p.minScrollExtent, p.maxScrollExtent) * dpr).round() / dpr;
    if ((goal - (_drift?.goal ?? p.pixels)).abs() < 1) return;
    if (reduceMotion(context)) {
      p.jumpTo(goal);
      return;
    }
    if (p is! ScrollPositionWithSingleContext) return;
    // A move asked for during another carries on at its speed: no kink.
    final path = SoftMove(
      from: p.pixels,
      to: goal,
      speed: _drift?.path.speedNow ?? 0,
      push: _drift?.path.pushNow ?? 0,
      seconds: time.inMilliseconds / 1000,
      pixel: 1 / dpr,
    );
    late final _Drift drift;
    drift = _Drift(p, path, p.context.vsync, goal, () {
      if (_drift == drift) _drift = null;
    });
    p.beginActivity(drift);
    _drift = drift;
  }

  /// The page is being scrolled by the reader: finger, fling, mouse or
  /// TalkBack. Our own moves have no user direction.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final hand =
        (n is UserScrollNotification && n.direction != ScrollDirection.idle) ||
        (n is ScrollUpdateNotification && n.dragDetails != null);
    if (hand) _byHand = true;
    if (hand || (_rest != null && n is ScrollUpdateNotification)) {
      _rest?.cancel();
      _rest = Timer(FollowSpoken.handRest, () {
        _rest = null;
        _follow();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => _FollowScope(
    state: this,
    child: Listener(
      onPointerDown: (_) => _fingers++,
      onPointerUp: (_) => _fingers = math.max(0, _fingers - 1),
      onPointerCancel: (_) => _fingers = math.max(0, _fingers - 1),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
    ),
  );
}

class _FollowScope extends InheritedWidget {
  const _FollowScope({required this.state, required super.child});
  final FollowSpokenState state;
  @override
  bool updateShouldNotify(_FollowScope old) => old.state != state;
}

/// From one place to another with no sudden change of speed or push: starts
/// at the speed the page already has, ends at rest (the smoothest such path,
/// a fifth-power curve).
@visibleForTesting
class SoftMove extends Simulation {
  SoftMove({
    required this.from,
    required this.to,
    required double speed,
    required double push,
    required this.seconds,
    required this.pixel,
  }) : _v = speed * seconds,
       _a = push * seconds * seconds / 2 {
    final d = to - from;
    _c3 = 10 * d - 6 * _v - 3 * _a;
    _c4 = -15 * d + 8 * _v + 3 * _a;
    _c5 = 6 * d - 3 * _v - _a;
  }

  final double from;
  final double to;
  final double seconds;

  /// Size of one screen pixel.
  final double pixel;
  final double _v;
  final double _a;
  late final double _c3;
  late final double _c4;
  late final double _c5;
  double _last = 0;

  /// Speed and push at the frame last drawn.
  double get speedNow => dx(_last);
  double get pushNow {
    final s = _last / seconds;
    if (s >= 1) return 0;
    return (2 * _a + s * (6 * _c3 + s * (12 * _c4 + s * 20 * _c5))) /
        (seconds * seconds);
  }

  @override
  double x(double time) {
    _last = time;
    final s = time / seconds;
    if (s >= 1) return to;
    final x = from + s * (_v + s * (_a + s * (_c3 + s * (_c4 + s * _c5))));
    return (x / pixel).round() * pixel;
  }

  @override
  double dx(double time) {
    final s = time / seconds;
    if (s >= 1) return 0;
    return (_v + s * (2 * _a + s * (3 * _c3 + s * (4 * _c4 + s * 5 * _c5)))) /
        seconds;
  }

  @override
  bool isDone(double time) => time >= seconds;
}

/// The page moving by itself. Buttons on it still work meanwhile, and a
/// touch stops it, as it stops a fling.
class _Drift extends BallisticScrollActivity {
  _Drift(
    ScrollActivityDelegate page,
    this.path,
    TickerProvider vsync,
    this.goal,
    this.onEnd,
  ) : super(page, path, vsync, false);

  final SoftMove path;
  final double goal;
  final VoidCallback onEnd;

  /// The list learning its own length on the way is no reason to stop.
  @override
  void applyNewDimensions() {}

  @override
  void dispose() {
    onEnd();
    super.dispose();
  }
}
