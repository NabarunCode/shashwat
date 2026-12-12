import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'swipe_effect.dart';

/// The 18-spoke chapter wheel: finished chapters in saffron, the rest dim.
/// A chapter's spoke fills outward in teal as its verses are read, so the
/// wheel moves from the first day, not only when a chapter is finished.
///
/// When a chapter is newly finished (D58), its spoke draws itself once:
/// saffron grows out from the hub over the teal, then the outer ring glows
/// once. Under a second, played the next time the wheel is on screen; with
/// "Remove animations" the spoke is simply there.
class ChapterWheel extends StatefulWidget {
  const ChapterWheel({
    super.key,
    required this.finished,
    this.current,
    this.size = 80,
    required this.semanticLabel,
    this.progress = const {},
    this.seen,
    this.onSeen,
  });

  /// Share of each chapter's verses read, 0 to 1, by chapter number.
  final Map<int, double> progress;

  /// Chapter numbers (1 to 18) that are finished.
  final Set<int> finished;
  final int? current;
  final double size;
  final String semanticLabel;

  /// Finished chapters already shown drawn. Null: nothing seen yet, so
  /// the current state is taken as seen without playing.
  final Set<int>? seen;

  /// Called with [finished] once the new spokes have been shown.
  final ValueChanged<Set<int>>? onSeen;

  static const duration = Duration(milliseconds: 900);

  @override
  State<ChapterWheel> createState() => _ChapterWheelState();
}

class _ChapterWheelState extends State<ChapterWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: ChapterWheel.duration,
    value: 1,
  );
  Set<int> _drawing = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  @override
  void didUpdateWidget(ChapterWheel old) {
    super.didUpdateWidget(old);
    _check();
  }

  ScrollPosition? _watching;

  void _check() {
    final onSeen = widget.onSeen;
    if (onSeen == null || _watching != null) return;
    final seen = widget.seen;
    final fresh = seen == null
        ? const <int>{}
        : widget.finished.difference(seen);
    if (seen != null && fresh.isEmpty) return;
    if (fresh.isEmpty || reduceMotion(context)) {
      onSeen(widget.finished);
      return;
    }
    // Play only once the wheel is really on screen (it can sit below the
    // fold); until then nothing is marked seen, so it waits for next time.
    _drawing = fresh;
    _c.value = 0;
    _watching = Scrollable.maybeOf(context)?.position;
    _watching?.addListener(_afterLayout);
    _afterLayout();
  }

  // Scroll notifications come before layout: measure after the frame.
  bool _queued = false;
  void _afterLayout() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      _maybeStart();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _maybeStart() {
    if (!mounted || _c.isAnimating || _c.value > 0) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    // Wholly inside the scrolling area (not under the pinned buttons or the
    // bar), else the whole screen when the wheel does not scroll.
    final port = _watching?.context.notificationContext?.findRenderObject();
    final area = port is RenderBox && port.hasSize
        ? port.localToGlobal(Offset.zero) & port.size
        : Offset.zero & MediaQuery.sizeOf(context);
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect.top < area.top || rect.bottom > area.bottom) return;
    _watching?.removeListener(_afterLayout);
    widget.onSeen?.call(widget.finished);
    // A short pause first, so the eye has landed on the wheel.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _watching?.removeListener(_afterLayout);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticLabel,
    image: true,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: _WheelPainter(
          widget.finished,
          widget.current,
          widget.progress,
          _c.value >= 1 ? const {} : _drawing,
          _c.value,
        ),
      ),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(
    this.finished,
    this.current,
    this.progress,
    this.drawing,
    this.t,
  );
  final Set<int> finished;
  final int? current;
  final Map<int, double> progress;
  final Set<int> drawing;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    const c = Offset(50, 50);
    final grow = drawing.isEmpty
        ? 1.0
        : Curves.easeInOutCubic.transform((t / 0.65).clamp(0.0, 1.0));
    final glow = drawing.isEmpty || t < 0.6
        ? 0.0
        : math.sin(((t - 0.6) / 0.4) * math.pi);
    final p = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      c,
      46,
      p
        ..color = Color.lerp(
          Palette.saffron,
          // Brighter, never paler than the cream page in light mode.
          Palette.isDark ? const Color(0xFFFFD58A) : const Color(0xFFE08A2C),
          glow,
        )!
        ..strokeWidth = 4 + 2 * glow,
    );
    canvas.drawCircle(
      c,
      40,
      p
        ..color = Palette.teal
        ..strokeWidth = 1.5,
    );
    p
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 18; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 18;
      final dir = Offset(math.cos(a), math.sin(a));
      final chapter = i + 1;
      if (finished.contains(chapter) && drawing.contains(chapter)) {
        // The teal of the reading so far, with saffron growing over it.
        p.color = Palette.line;
        canvas.drawLine(c + dir * 12, c + dir * 38, p);
        p.color = Palette.teal;
        canvas.drawLine(c + dir * 14, c + dir * 36, p);
        if (grow > 0) {
          p.color = Palette.saffron;
          canvas.drawLine(c + dir * 12, c + dir * (12 + 26 * grow), p);
        }
        continue;
      }
      if (finished.contains(chapter)) {
        p.color = Palette.saffron;
        canvas.drawLine(c + dir * 12, c + dir * 38, p);
        continue;
      }
      p.color = chapter == current
          ? Palette.teal.withValues(alpha: 0.35)
          : Palette.line;
      canvas.drawLine(c + dir * 12, c + dir * 38, p);
      final share = (progress[chapter] ?? 0).clamp(0.0, 1.0);
      if (share > 0) {
        p.color = Palette.teal;
        // At least a quarter spoke, so one verse read is visible.
        final len = 26 * math.max(share, 0.25);
        canvas.drawLine(c + dir * 14, c + dir * (14 + len - 2), p);
      }
    }
    canvas.drawCircle(c, 11, Paint()..color = Palette.ground);
    canvas.drawCircle(
      c,
      11,
      p
        ..color = Palette.teal
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.t != t ||
      old.current != current ||
      !setEquals(old.finished, finished) ||
      !setEquals(old.drawing, drawing) ||
      !mapEquals(old.progress, progress);
}
