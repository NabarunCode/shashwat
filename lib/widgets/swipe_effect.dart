import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// How long Previous and Next take to slide to the next verse, and the curve:
/// quick to start, soft to land.
const swipeDuration = Duration(milliseconds: 320);
const swipeCurve = Curves.easeOutCubic;

/// True when the phone asks for less motion (Android "Remove animations").
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Remembers where the last flick was heading, so flicks chain like a photo
/// gallery: a flick made while the page is still settling goes one past the
/// page it was settling to, not back to it. Feed [dragFrom] from the
/// pager's ScrollStartNotification (see [SwipeChain.listen]).
class SwipeChain {
  /// Page the last flick was heading to.
  int? lastTarget;

  /// Where the current drag started, in pixels.
  double? dragFrom;

  /// Where Previous (-1) or Next (+1) should go: one past the page the
  /// pager is heading to while it still moves (taps chain like flicks,
  /// D54), else one from where it rests. Before 19 Dec a tap early in a
  /// slide rounded back to the page being left and was lost.
  int stepFrom(PageController controller, int delta, int resting) {
    final page = controller.page ?? resting.toDouble();
    final last = lastTarget;
    final moving =
        (page - page.round()).abs() > 0.001 ||
        (controller.hasClients &&
            controller.position.isScrollingNotifier.value);
    return (moving && last != null ? last : page.round()) + delta;
  }

  /// Turns [controller] to page [to] for the phone's player (D92). With the
  /// app on screen the verse slides over as with Next; behind another app
  /// nothing moves, so it goes straight there and draws once, ready for
  /// when the reader comes back.
  void turnTo(BuildContext context, PageController controller, int to) {
    final binding = WidgetsBinding.instance;
    final seen = binding.lifecycleState;
    lastTarget = to;
    if ((seen == null || seen == AppLifecycleState.resumed) &&
        !reduceMotion(context) &&
        !controller.position.isScrollingNotifier.value) {
      controller.animateToPage(to, duration: swipeDuration, curve: swipeCurve);
      return;
    }
    controller.jumpToPage(to);
    binding.scheduleForcedFrame();
  }

  /// Wrap a pager in this to record where each drag starts.
  Widget listen({required Widget child}) =>
      NotificationListener<ScrollStartNotification>(
        onNotification: (n) {
          if (n.depth == 0 && n.dragDetails != null) {
            dragFrom = n.metrics.pixels;
          }
          return false;
        },
        child: child,
      );
}

/// Page physics for verse swiping: follows the finger, then settles with a
/// critically damped spring (no wobble, no bounce at the ends). With a
/// [chain], a flick during the settle moves on to the next page (after
/// code 28: swipes had to wait for the last one to settle).
class VersePagePhysics extends PageScrollPhysics {
  const VersePagePhysics({this.chain, super.parent});

  final SwipeChain? chain;

  @override
  VersePagePhysics applyTo(ScrollPhysics? ancestor) =>
      VersePagePhysics(chain: chain, parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 0.5, stiffness: 110, ratio: 1);

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final c = chain;
    final w = position.viewportDimension;
    if (c == null ||
        w <= 0 ||
        position.outOfRange ||
        !position.hasContentDimensions) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tol = toleranceFor(position);
    var page = position.pixels / w;
    if (velocity < -tol.velocity) {
      page -= 0.5;
    } else if (velocity > tol.velocity) {
      page += 0.5;
    }
    var target = page.round();
    // Flicked again before the last flick settled: carry on past the page
    // it was heading to, the way a gallery does.
    final from = c.dragFrom;
    final last = c.lastTarget;
    if (from != null && last != null) {
      final unsettled = (from / w - (from / w).round()).abs() > 0.01;
      if (unsettled && velocity > tol.velocity && last * w >= from - 1) {
        target = last + 1;
      } else if (unsettled &&
          velocity < -tol.velocity &&
          last * w <= from + 1) {
        target = last - 1;
      }
    }
    // An endless list (Verse of the day) has no last page.
    if (position.maxScrollExtent.isFinite) {
      target = target.clamp(
        (position.minScrollExtent / w).round(),
        (position.maxScrollExtent / w).round(),
      );
    }
    c.lastTarget = target;
    c.dragFrom = null;
    final to = target * w;
    if ((to - position.pixels).abs() < tol.distance &&
        velocity.abs() < tol.velocity) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      to,
      velocity,
      tolerance: tol,
    );
  }
}

/// How far the verse underneath moves while a new one is laid over it, as
/// a share of the screen width (D81).
const swipeUnderTravel = 0.25;

/// Width of the soft shadow on the edge of the verse being laid on top.
const swipeShadowWidth = 36.0;

/// Wraps page [index] of a PageView driven by [controller]. Verses lie like
/// sheets of paper (D81): the verse further right lies on top and slides in
/// flat with a soft shadow on its leading edge; the verse underneath moves
/// only a quarter of the way and slips back a touch in depth. Cheap: one
/// transform, one rectangle clip on the verse underneath (so nothing of it
/// shows through the sheet over it) and one painted gradient; nothing at all
/// when the phone asks for less motion. Pair with [BleedBackdrop], which
/// lays the pictures the same way.
class SwipePageEffect extends StatelessWidget {
  const SwipePageEffect({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return AnimatedBuilder(
      animation: controller,
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        var delta = 0.0;
        var w = 0.0;
        if (controller.hasClients &&
            controller.position.hasContentDimensions &&
            controller.position.hasViewportDimension) {
          delta = ((controller.page ?? index.toDouble()) - index).clamp(
            -1.0,
            1.0,
          );
          w = controller.position.viewportDimension;
        }
        if (delta.abs() < 0.001) delta = 0;
        final under = delta > 0;
        final d = delta.abs();
        // Always the same wrappers, also at rest: swapping them in and out
        // threw the whole verse away and built it again as each slide
        // started and landed (the bottom fade blinked; 19 Dec 2026). No
        // dimming (D79): a see-through page cost a whole extra layer.
        return Transform.translate(
          offset: Offset(under ? (1 - swipeUnderTravel) * delta * w : 0, 0),
          child: Transform.scale(
            scale: under ? 1 - 0.03 * d : 1,
            child: Stack(
              fit: StackFit.passthrough,
              clipBehavior: Clip.none,
              children: [
                ClipRect(
                  clipper: _RightEdge(
                    under ? w * (1 - (1 - swipeUnderTravel) * d) : null,
                  ),
                  clipBehavior: under ? Clip.hardEdge : Clip.none,
                  child: child,
                ),
                if (!under && d > 0)
                  Positioned(
                    left: -swipeShadowWidth,
                    top: 0,
                    bottom: 0,
                    width: swipeShadowWidth,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            // Softer on the light page: the same shadow
                            // read as a dark bar on cream.
                            colors: Palette.isDark
                                ? const [Color(0x00000000), Color(0x80000000)]
                                : const [Color(0x00000000), Color(0x47000000)],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Cuts the verse underneath off where the sheet laid over it begins.
class _RightEdge extends CustomClipper<Rect> {
  const _RightEdge(this.right);

  /// Right edge in the page's own coordinates; null keeps the whole page.
  final double? right;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    -size.width,
    -size.height,
    (right ?? size.width).clamp(0.0, size.width),
    size.height * 2,
  );

  @override
  bool shouldReclip(_RightEdge oldClipper) => oldClipper.right != right;
}
