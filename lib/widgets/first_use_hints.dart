import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';
import 'swipe_effect.dart';

/// Where a first-use hint can be asked for (D41).
enum HintPlace { simpleHome, fullHome, verse }

/// Which hint [place] should ask for now, or null (D41).
///
/// - One hint at a time and one per open of the app, so they spread over
///   the first days. Never while the swipe hint (D30) is still on screen.
/// - Simple view: text size on the first open (the readers who need it
///   most), then language on a later open.
/// - Full view: language from the second open; text size once the reader
///   has stayed on one verse for a while, or from the third open.
HintKind? nextHint(AppState s, HintPlace place, {bool dwelled = false}) {
  if (s.mode == null || s.listening) return null;
  final language = s.opens >= 2 && !s.hintSeen(HintKind.language);
  final size = !s.hintSeen(HintKind.textSize);
  // After a verse was heard to the end, on a verse screen (D93).
  // Only where a Listen button that plays on is on screen: today's verse
  // plays one verse, so the tip waits for a verse that plays on.
  final listenOn =
      s.hintPending(HintKind.playsOn) && s.hasHintTarget(HintKind.playsOn);
  switch (place) {
    case HintPlace.simpleHome:
      if (!s.swipeHintSeen) return null;
      // Once, from day 3, before any other (D120). At big text the link is
      // at the end of the page: the tip waits until it is on screen.
      if (s.hintPending(HintKind.fullView) &&
          s.fromDayThree &&
          HintTarget.onScreen(HintKind.fullView)) {
        return HintKind.fullView;
      }
      if (size) return HintKind.textSize;
      if (language) return HintKind.language;
      if (listenOn) return HintKind.playsOn;
    case HintPlace.fullHome:
      if (language) return HintKind.language;
      if (size && s.opens >= 3) return HintKind.textSize;
    case HintPlace.verse:
      if (!s.swipeHintSeen) return null;
      if (size && dwelled) return HintKind.textSize;
      if (listenOn) return HintKind.playsOn;
  }
  return null;
}

/// Asks for the right hint on a screen, after a quiet start: nothing in the
/// first 10 s on the screen, and on the verse screen the text size hint
/// only after 30 s on one verse.
class FirstUseHints extends StatefulWidget {
  const FirstUseHints({
    super.key,
    required this.place,
    required this.child,
    this.pageKey,
  });

  final HintPlace place;

  /// The verse on screen; the stay on one verse restarts when it changes.
  final Object? pageKey;
  final Widget child;

  static const dwell = Duration(seconds: 30);

  @override
  State<FirstUseHints> createState() => _FirstUseHintsState();
}

class _FirstUseHintsState extends State<FirstUseHints> {
  Timer? _quiet;
  Timer? _dwell;
  bool _quietOver = false;
  bool _dwelled = false;
  bool _started = false;

  /// The day the quiet start was for; a new day gets its own (D120).
  String? _quietDay;

  void _startQuiet(AppState s) {
    _quietDay = s.todayKey;
    _quietOver = false;
    _quiet?.cancel();
    _quiet = Timer(AppState.hintQuietStart, () {
      _quietOver = true;
      _maybeShow();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.state(context);
    final pending = s.anyHintPending;
    if (!_started && pending) {
      _started = true;
      _startQuiet(s);
      _startDwell();
    } else if (pending && _quietDay != s.todayKey) {
      _startQuiet(s);
    }
    if (!pending) _stop();
    _maybeShow();
  }

  @override
  void didUpdateWidget(FirstUseHints old) {
    super.didUpdateWidget(old);
    if (old.pageKey != widget.pageKey && _started) {
      _dwelled = false;
      _startDwell();
    }
  }

  void _startDwell() {
    _dwell?.cancel();
    if (widget.place != HintPlace.verse) return;
    _dwell = Timer(FirstUseHints.dwell, () {
      _dwelled = true;
      _maybeShow();
    });
  }

  void _stop() {
    _quiet?.cancel();
    _dwell?.cancel();
  }

  void _maybeShow() {
    if (!_quietOver) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only the screen on top asks (Full home stays under the verse screen).
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      final s = AppScope.state(context);
      if (s.activeHint != null) return;
      final k = nextHint(s, widget.place, dwelled: _dwelled);
      if (k != null) s.showHint(k);
    });
    // A timer can fire with no frame coming; ask for one.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.place != HintPlace.simpleHome) return widget.child;
    // At big text the Full view link scrolls with the page (D120): its tip
    // may be due once it is in view, and ends when the page moves.
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        final s = AppScope.state(context);
        if (n is ScrollStartNotification &&
            s.activeHint == HintKind.fullView &&
            HintTarget.scrolls(HintKind.fullView)) {
          s.dismissHint(HintKind.fullView);
        } else if (n is ScrollEndNotification &&
            s.hintPending(HintKind.fullView)) {
          _maybeShow();
        }
        return false;
      },
      child: widget.child,
    );
  }
}

/// Wraps a header button. While its hint is on, a soft ring pulses around
/// it and a one-line bubble below says what it does. Using the button,
/// tapping the bubble, or 12 s going by hides it. It never opens anything
/// by itself.
class HintTarget extends StatefulWidget {
  const HintTarget({
    super.key,
    required this.kind,
    required this.child,
    this.clearOf,
  });

  final HintKind kind;
  final Widget child;

  /// The bubble sits above this instead of right above the child, so it
  /// never covers Listen, Previous and Next (D120).
  final GlobalKey? clearOf;

  static final _mounted = <_HintTargetState>{};

  /// A [kind] target is fully on screen now.
  static bool onScreen(HintKind kind) =>
      _mounted.any((t) => t.widget.kind == kind && t._onScreen);

  /// How long a hint stays if nobody touches it.
  static const showFor = Duration(seconds: 12);

  /// A [kind] target sits inside a page that scrolls.
  static bool scrolls(HintKind kind) => _mounted.any(
    (t) => t.widget.kind == kind && Scrollable.maybeOf(t.context) != null,
  );

  @override
  State<HintTarget> createState() => _HintTargetState();
}

class _HintTargetState extends State<HintTarget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  final _portal = OverlayPortalController();
  final _key = GlobalKey();
  Timer? _hide;
  bool _on = false;
  AppState? _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.state(context);
    if (_state == null) {
      _state = s;
      HintTarget._mounted.add(this);
      s.hintTargetMounted(widget.kind);
    }
    final on =
        s.activeHint == widget.kind &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (on == _on) return;
    _on = on;
    if (on) {
      if (!reduceMotion(context)) _pulse.repeat();
      _hide = Timer(HintTarget.showFor, _dismiss);
      // After layout, so the bubble knows where the button is.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _on) setState(_portal.show);
      });
    } else {
      _pulse
        ..stop()
        ..value = 0;
      _hide?.cancel();
      // Not during this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_on && _portal.isShowing) setState(_portal.hide);
      });
    }
  }

  /// Inside the page it scrolls with (or the screen, when pinned).
  bool get _onScreen {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return false;
    final scroll = Scrollable.maybeOf(context);
    if (scroll == null) return true;
    // Once the page rests, or the bubble would sit where the link was.
    final at = scroll.position;
    if (at.isScrollingNotifier.value || at.outOfRange) return false;
    final page = scroll.context.findRenderObject()! as RenderBox;
    final top = box.localToGlobal(Offset.zero, ancestor: page).dy;
    return top >= 0 && top + box.size.height <= page.size.height;
  }

  void _dismiss() {
    if (mounted) AppScope.state(context).dismissHint(widget.kind);
  }

  @override
  void dispose() {
    HintTarget._mounted.remove(this);
    _state?.hintTargetGone(widget.kind);
    // Gone with its page while the tip shows: the tip is over too.
    final s = _state;
    if (_on && s != null && widget.kind == HintKind.fullView) {
      scheduleMicrotask(() => s.dismissHint(HintKind.fullView));
    }
    _hide?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Wide buttons get a rounded rectangle, round ones a circle.
    final wide =
        widget.kind == HintKind.playsOn || widget.kind == HintKind.fullView;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _bubble,
      child: Stack(
        key: _key,
        clipBehavior: Clip.none,
        children: [
          if (_on)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final t = _pulse.value;
                    return Transform.scale(
                      scale:
                          1 +
                          switch (widget.kind) {
                                HintKind.playsOn => 0.08,
                                HintKind.fullView => 0.06,
                                _ => 0.35,
                              } *
                              t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: wide ? BoxShape.rectangle : BoxShape.circle,
                          borderRadius: wide ? BorderRadius.circular(16) : null,
                          border: Border.all(
                            color: Palette.teal.withValues(
                              alpha: reduceMotion(context) ? 1 : 1 - t,
                            ),
                            width: 3,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
  }

  Widget _bubble(BuildContext overlayContext) {
    if (!_on) return const SizedBox.shrink();
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return const SizedBox.shrink();
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final rect = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final width = overlay.size.width;
    final big = AppScope.state(context).mode == AppMode.simple;
    final l10n = context.l10n;
    final text = switch (widget.kind) {
      HintKind.language => l10n.hintLanguage,
      HintKind.textSize => l10n.hintTextSize,
      HintKind.playsOn => l10n.hintListenOn,
      HintKind.fullView => l10n.hintFullViewBody,
    };
    final fullView = widget.kind == HintKind.fullView;
    final clear =
        widget.clearOf?.currentContext?.findRenderObject() as RenderBox?;
    // What a bubble above its button sits on. Its pointer dips a little past
    // the pinned row's line, so no cut-off text shows under the bubble.
    final edge = clear == null || !clear.hasSize
        ? rect.top
        : clear.localToGlobal(Offset.zero, ancestor: overlay).dy + 10;
    const side = 16.0, arrow = 10.0;
    // The Full view tip says more: as wide as the phone, in two short lines.
    final maxW = math.min(fullView ? 440.0 : 340.0, width - 2 * side);
    // Slides along under the header with the button: right-aligned under a
    // button at the right edge, never past either screen margin.
    final ax = (((rect.center.dx - side) / (width - 2 * side)) * 2 - 1).clamp(
      -1.0,
      1.0,
    );
    // A button low on the screen (Listen, D93) gets its bubble above it.
    final above = rect.center.dy > overlay.size.height / 2;
    final pointer = CustomPaint(
      size: const Size(2 * arrow, arrow),
      painter: _Arrow(fill: Palette.surface, edge: Palette.teal),
    );
    final body = Text(
      text,
      style: TextStyle(
        fontFamily: bodyFontOf(context),
        // The language hint names all three scripts.
        fontFamilyFallback: const ['Hind', 'HindSiliguri'],
        fontSize: big && !fullView ? 19 : 16,
        fontWeight: fullView ? FontWeight.w400 : FontWeight.w600,
        height: 1.3,
        color: Palette.text,
      ),
    );
    return Stack(
      children: [
        Positioned(
          top: above ? edge - 4 - arrow : rect.bottom + 4,
          left: rect.center.dx - arrow,
          child: above ? RotatedBox(quarterTurns: 2, child: pointer) : pointer,
        ),
        Positioned(
          top: above ? null : rect.bottom + 4 + arrow - 1.5,
          bottom: above ? overlay.size.height - (edge - 4 - arrow + 1.5) : null,
          left: side,
          right: side,
          child: Align(
            alignment: Alignment(ax, above ? 1 : -1),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Semantics(
                liveRegion: true,
                button: true,
                child: Material(
                  key: ValueKey('hint-${widget.kind.name}'),
                  color: Palette.surface,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Palette.teal, width: 1.5),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _dismiss,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: fullView
                            ? Row(
                                children: [
                                  // The link's own icon, so the two match.
                                  Icon(
                                    Icons.auto_stories_outlined,
                                    size: 28,
                                    color: Palette.teal,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.hintFullViewTitle,
                                          style: TextStyle(
                                            fontFamily: bodyFontOf(context),
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            height: 1.3,
                                            color: Palette.textBright,
                                          ),
                                        ),
                                        body,
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : body,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The small pointer from the bubble up to its button.
class _Arrow extends CustomPainter {
  _Arrow({required this.fill, required this.edge});
  final Color fill;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Arrow old) => old.fill != fill || old.edge != edge;
}
