import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../audio/word_times.dart';
import 'swipe_effect.dart';

/// Keeps the word Listen is reading on the screen (D100, 24 Dec 2026): when
/// it comes near the bottom of a verse longer than the screen, the page
/// glides up so its line sits about a third down, with the next lines in
/// view. One glide every few lines, not one per line, so the text rests
/// while it is read.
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
  });

  final ScrollController controller;
  final Widget child;

  /// How long a glide takes.
  static const duration = Duration(milliseconds: 450);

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

  /// Where the glide under way ends.
  double? _goal;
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
      if (!_byHand) _glide(p, p.minScrollExtent);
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
    // Judged from where a glide under way will rest, not from midway.
    final at = _goal ?? p.pixels;
    if (top >= at && top + line <= at + view - room) return;
    final above = math.min(view * 0.3, math.max(0.0, (view - line) / 2));
    _glide(p, top - above);
  }

  void _glide(ScrollPosition p, double to) {
    final goal = to.clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((goal - (_goal ?? p.pixels)).abs() < 1) return;
    if (reduceMotion(context)) {
      p.jumpTo(goal);
      return;
    }
    _goal = goal;
    unawaited(
      p
          .animateTo(
            goal,
            duration: FollowSpoken.duration,
            curve: Curves.easeInOutCubic,
          )
          // Also when a finger stops it on the way.
          .whenComplete(() {
            if (_goal == goal) _goal = null;
          }),
    );
  }

  /// The page is being scrolled by the reader: finger, fling, mouse or
  /// TalkBack. Our own glides have no user direction.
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
