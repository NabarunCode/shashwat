import 'package:material_ui/material_ui.dart';

/// How long Previous and Next take to slide to the next verse, and the curve:
/// quick to start, soft to land.
const swipeDuration = Duration(milliseconds: 320);
const swipeCurve = Curves.easeOutCubic;

/// True when the phone asks for less motion (Android "Remove animations").
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Page physics for verse swiping: follows the finger, then settles with a
/// critically damped spring (no wobble, no bounce at the ends).
class VersePagePhysics extends PageScrollPhysics {
  const VersePagePhysics({super.parent});

  @override
  VersePagePhysics applyTo(ScrollPhysics? ancestor) =>
      VersePagePhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 0.5, stiffness: 110, ratio: 1);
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
        final d = delta.abs();
        if (d < 0.001) return child!;
        // The page leaving fades to 45% and slips back a touch in depth.
        return Opacity(
          opacity: 1 - 0.55 * d,
          child: Transform.scale(scale: 1 - 0.04 * d, child: child),
        );
      },
    );
  }
}
