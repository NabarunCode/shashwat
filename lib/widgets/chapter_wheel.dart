import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The 18-spoke chapter wheel: finished chapters in saffron, the current one
/// in teal, the rest dim.
class ChapterWheel extends StatelessWidget {
  const ChapterWheel({
    super.key,
    required this.finished,
    this.current,
    this.size = 80,
    required this.semanticLabel,
  });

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
      painter: _WheelPainter(finished, current),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.finished, this.current);
  final Set<int> finished;
  final int? current;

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
      p.color = finished.contains(chapter)
          ? Palette.saffron
          : chapter == current
          ? Palette.teal
          : Palette.line;
      canvas.drawLine(c + dir * 12, c + dir * 38, p);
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
      old.current != current || old.finished.length != finished.length;
}
