import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'follow_spoken.dart';

/// Fades the bottom edge of a scroll view only while there is more below,
/// so it reads as "scroll for more" and never dims the last line (D55: the
/// passage link at the end of a Simple page looked switched off).
///
/// [builder] gets the controller to hand to its scroll view: the fade reads
/// it while drawing, so a verse is right from its very first frame (it used
/// to show unfaded for a frame or two, then fade: a blink at the bottom).
class ScrollFade extends StatefulWidget {
  const ScrollFade({super.key, required this.builder});
  final Widget Function(ScrollController controller) builder;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  final _controller = ScrollController();
  bool _more = false;

  // Built once per new widget: the fade flipping must not rebuild the list.
  Widget? _child;

  @override
  void didUpdateWidget(ScrollFade old) {
    super.didUpdateWidget(old);
    _child = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// More below, read from the list itself: drawing comes after layout,
  /// so this is known even on the first frame.
  bool get _moreNow {
    if (_controller.positions.length != 1) return _more;
    final p = _controller.position;
    if (!p.hasContentDimensions || !p.hasPixels) return _more;
    return p.extentAfter > 1;
  }

  bool _update(ScrollMetrics m) {
    final more = m.extentAfter > 1;
    if (more == _more) return false;
    // A scroll can start during layout (content grew under a resting list):
    // set the fade after that frame, never in the middle of it.
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      binding.addPostFrameCallback((_) {
        if (mounted && _more != more) setState(() => _more = more);
      });
    } else {
      setState(() => _more = more);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _update(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _update(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          // [_more] only asks for a redraw when it flips; the drawing
          // itself reads the list.
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF),
              _moreNow ? const Color(0x00FFFFFF) : const Color(0xFFFFFFFF),
            ],
            stops: const [0.96, 1],
          ).createShader(rect),
          // The page follows the word Listen reads (D100): here, so every
          // verse screen has it.
          child: _child ??= FollowSpoken(
            controller: _controller,
            child: widget.builder(_controller),
          ),
        ),
      ),
    );
  }
}
