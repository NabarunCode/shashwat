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
      s.hintPending(HintKind.listenOn) && s.hasHintTarget(HintKind.listenOn);
  switch (place) {
    case HintPlace.simpleHome:
      if (!s.swipeHintSeen) return null;
      if (size) return HintKind.textSize;
      if (language) return HintKind.language;
      if (listenOn) return HintKind.listenOn;
    case HintPlace.fullHome:
      if (language) return HintKind.language;
      if (size && s.opens >= 3) return HintKind.textSize;
    case HintPlace.verse:
      if (!s.swipeHintSeen) return null;
      if (size && dwelled) return HintKind.textSize;
      if (listenOn) return HintKind.listenOn;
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.state(context);
    final pending = s.anyHintPending;
    if (!_started && pending) {
      _started = true;
      _quiet = Timer(AppState.hintQuietStart, () {
        _quietOver = true;
        _maybeShow();
      });
      _startDwell();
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
  Widget build(BuildContext context) => widget.child;
}

/// Wraps a header button. While its hint is on, a soft ring pulses around
/// it and a one-line bubble below says what it does. Using the button,
/// tapping the bubble, or 12 s going by hides it. It never opens anything
/// by itself.
class HintTarget extends StatefulWidget {
  const HintTarget({super.key, required this.kind, required this.child});

  final HintKind kind;
  final Widget child;

  /// How long a hint stays if nobody touches it.
  static const showFor = Duration(seconds: 12);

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

  void _dismiss() {
    if (mounted) AppScope.state(context).dismissHint(widget.kind);
  }

  @override
  void dispose() {
    _state?.hintTargetGone(widget.kind);
    _hide?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                          (widget.kind == HintKind.listenOn ? 0.08 : 0.35) * t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: widget.kind == HintKind.listenOn
                              ? BoxShape.rectangle
                              : BoxShape.circle,
                          borderRadius: widget.kind == HintKind.listenOn
                              ? BorderRadius.circular(16)
                              : null,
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
      HintKind.listenOn => l10n.hintListenOn,
    };
    const side = 16.0, arrow = 10.0;
    final maxW = math.min(340.0, width - 2 * side);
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
    return Stack(
      children: [
        Positioned(
          top: above ? rect.top - 4 - arrow : rect.bottom + 4,
          left: rect.center.dx - arrow,
          child: above ? RotatedBox(quarterTurns: 2, child: pointer) : pointer,
        ),
        Positioned(
          top: above ? null : rect.bottom + 4 + arrow - 1.5,
          bottom: above
              ? overlay.size.height - (rect.top - 4 - arrow + 1.5)
              : null,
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
                        child: Text(
                          text,
                          style: TextStyle(
                            fontFamily: bodyFontOf(context),
                            // The language hint names all three scripts.
                            fontFamilyFallback: const ['Hind', 'HindSiliguri'],
                            fontSize: big ? 19 : 16,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                            color: Palette.text,
                          ),
                        ),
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
