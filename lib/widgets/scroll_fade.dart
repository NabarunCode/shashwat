import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Fades the bottom edge of a scroll view only while there is more below,
/// so it reads as "scroll for more" and never dims the last line (D55: the
/// passage link at the end of a Simple page looked switched off).
class ScrollFade extends StatefulWidget {
  const ScrollFade({super.key, required this.child});
  final Widget child;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  bool _more = false;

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
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF),
              _more ? const Color(0x00FFFFFF) : const Color(0xFFFFFFFF),
            ],
            stops: const [0.96, 1],
          ).createShader(rect),
          child: widget.child,
        ),
      ),
    );
  }
}
