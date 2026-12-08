import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The 18-spoke chapter wheel: finished chapters in saffron, the rest dim.
/// A chapter's spoke fills outward in teal as its verses are read, so the
/// wheel moves from the first day, not only when a chapter is finished.
class ChapterWheel extends StatelessWidget {
  const ChapterWheel({
    super.key,
    required this.finished,
    this.current,
    this.size = 80,
    required this.semanticLabel,
    this.progress = const {},
  });

  /// Share of each chapter's verses read, 0 to 1, by chapter number.
  final Map<int, double> progress;

  /// Chapter numbers (1 to 18) that are finished.
  final Set<int> finished;
  final int? current;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _WheelPainter(finished, current, progress),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.finished, this.current, this.progress);
  final Set<int> finished;
  final int? current;
  final Map<int, double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    const c = Offset(50, 50);
    final p = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      c,
      46,
      p
        ..color = Palette.saffron
        ..strokeWidth = 4,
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
      old.current != current ||
      old.finished.length != finished.length ||
      !mapEquals(old.progress, progress);
}
