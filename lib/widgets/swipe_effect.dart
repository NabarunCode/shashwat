import 'package:material_ui/material_ui.dart';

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
    final maxPage = (position.maxScrollExtent / w).round();
    final minPage = (position.minScrollExtent / w).round();
    target = target.clamp(minPage, maxPage);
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

/// Wraps page [index] of a PageView driven by [controller]: as it moves away
/// from the centre it fades a little and drifts back, so a swipe feels like
/// turning a page rather than a hard cut. Cheap: one opacity and one transform
/// per visible page, and nothing at all when the phone asks for less motion.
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
        if (controller.hasClients &&
            controller.position.hasContentDimensions &&
            controller.position.hasViewportDimension) {
          delta = ((controller.page ?? index.toDouble()) - index).clamp(
            -1.0,
            1.0,
          );
        }
        final d = delta.abs() < 0.001 ? 0.0 : delta.abs();
        // The page leaving fades to 45% and slips back a touch in depth.
        // Always the same two wrappers, also at rest: swapping them in and
        // out threw the whole verse away and built it again as each slide
        // started and landed (the bottom fade blinked; 19 Dec 2026). At
        // rest the opacity is 1, which draws straight through, no layer.
        return Opacity(
          opacity: 1 - 0.55 * d,
          child: Transform.scale(scale: 1 - 0.04 * d, child: child),
        );
      },
    );
  }
}
