import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';
import 'swipe_effect.dart';

/// One-time hint that verses can be swiped (D30). Wraps the verse pager.
///
/// The first time a verse is shown, the page slides about a third of the way
/// toward the next verse and springs back, and a small line with a hand icon
/// says "Swipe to see the next verse". It goes for good on the first swipe,
/// Previous or Next, or a tap on the line. With "Remove animations" on, the
/// line shows without the slide.
class SwipeHint extends StatefulWidget {
  const SwipeHint({
    super.key,
    required this.controller,
    required this.hasNext,
    required this.child,
  });

  final PageController controller;

  /// False on the last verse: nothing to swipe to, so no hint.
  final bool hasNext;
  final Widget child;

  /// How far the page peeks toward the next verse, as a share of its width.
  static const peek = 0.33;

  @override
  State<SwipeHint> createState() => _SwipeHintState();
}

class _SwipeHintState extends State<SwipeHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _nudge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..addListener(_applyNudge);

  // Wait a moment so the reader sees the verse first, slide out, hold, back.
  static final _shape = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 600),
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: swipeCurve)),
      weight: 550,
    ),
    TweenSequenceItem(tween: ConstantTween(1), weight: 150),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 600,
    ),
  ]);

  double? _base;
  bool _started = false;

  bool get _showing => widget.hasNext && !AppScope.state(context).swipeHintSeen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !_showing || reduceMotion(context)) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.controller.hasClients) return;
      _base = widget.controller.position.pixels;
      _nudge.forward();
    });
  }

  void _applyNudge() {
    final base = _base;
    if (base == null || !widget.controller.hasClients) return;
    final p = widget.controller.position;
    p.jumpTo(
      base +
          _shape.transform(_nudge.value) * SwipeHint.peek * p.viewportDimension,
    );
  }

  /// Stops the slide where it is and puts the page back.
  void _stopNudge() {
    if (!_nudge.isAnimating) return;
    _nudge.stop();
    final base = _base;
    if (base != null && widget.controller.hasClients) {
      widget.controller.position.jumpTo(base);
    }
  }

  void _dismiss() {
    _stopNudge();
    AppScope.state(context).swipeHintSeen = true;
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showing = _showing;
    final big = AppScope.state(context).mode == AppMode.simple;
    return Stack(
      children: [
        NotificationListener<ScrollStartNotification>(
          onNotification: (n) {
            // The reader's own finger on the pager: they know how to swipe.
            if (showing && n.depth == 0 && n.dragDetails != null) _dismiss();
            return false;
          },
          child: widget.child,
        ),
        if (showing)
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Center(
              child: Semantics(
                button: true,
                child: Material(
                  key: const ValueKey('swipe-hint'),
                  color: Palette.surface,
                  elevation: 3,
                  shape: StadiumBorder(
                    side: BorderSide(color: Palette.teal, width: 1.5),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _dismiss,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swipe_left,
                              color: Palette.teal,
                              size: big ? 28 : 24,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                context.l10n.swipeHint,
                                style: TextStyle(
                                  fontSize: big ? 19 : 16,
                                  fontWeight: FontWeight.w600,
                                  color: Palette.text,
                                ),
                              ),
                            ),
                          ],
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
