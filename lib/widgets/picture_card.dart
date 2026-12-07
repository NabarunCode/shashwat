import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Placeholder picture card. The real cards will be hand-checked images made
/// with FLUX.1 [schnell] and downloaded per chapter; until then each verse
/// gets a simple drawn scene from its "picture.motif", so cards still look
/// different from one another.
class PictureCard extends StatelessWidget {
  const PictureCard({
    super.key,
    required this.motif,
    required this.semanticLabel,
    this.height = 118,
    this.borderRadius = BorderRadius.zero,
  });

  final String? motif;
  final String semanticLabel;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _ScenePainter(motif)),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.motif);
  final String? motif;

  // The scene is drawn on a 390 x 128 canvas (the mockup's view box) and
  // scaled to cover the card, like SVG "xMidYMid slice".
  static const _w = 390.0, _h = 128.0, _top = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.max(size.width / _w, size.height / _h);
    canvas
      ..save()
      ..translate((size.width - _w * scale) / 2, (size.height - _h * scale) / 2)
      ..scale(scale)
      ..translate(0, -_top);

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 390, 160),
      fill..color = Palette.picture,
    );

    // Sun, moved per motif so cards differ even before real art exists.
    final sunX = 60.0 + ((motif ?? '').hashCode.abs() % 280);
    canvas.drawCircle(
      Offset(sunX, 38),
      20,
      fill..color = Palette.pictureSun.withValues(alpha: 0.9),
    );

    // Ground or water.
    final ground = Path()
      ..moveTo(0, 112)
      ..cubicTo(60, 104, 120, 118, 195, 110)
      ..cubicTo(260, 102, 330, 102, 390, 110)
      ..lineTo(390, 160)
      ..lineTo(0, 160)
      ..close();
    canvas.drawPath(ground, fill..color = Palette.pictureDeep);
    final ripple = Path()
      ..moveTo(0, 124)
      ..cubicTo(70, 118, 150, 130, 230, 122)
      ..cubicTo(290, 118, 350, 118, 390, 124);
    canvas.drawPath(
      ripple,
      stroke
        ..color = Palette.pictureShell.withValues(alpha: 0.5)
        ..strokeWidth = 1.5,
    );

    switch (motif) {
      case 'tortoise':
        _tortoise(canvas, fill, stroke);
      case 'lamp':
        _lamp(canvas, fill, stroke);
      case 'ocean':
        _ocean(canvas, stroke);
      default:
        _symbol(canvas, fill, stroke);
    }
    canvas.restore();
  }

  void _tortoise(Canvas c, Paint fill, Paint stroke) {
    c.drawOval(
      Rect.fromCenter(center: const Offset(190, 108), width: 144, height: 20),
      fill..color = const Color(0xFF071C1F).withValues(alpha: 0.35),
    );
    final shell = Path()
      ..moveTo(128, 104)
      ..cubicTo(128, 66, 160, 48, 192, 48)
      ..cubicTo(224, 48, 256, 66, 256, 104)
      ..close();
    c.drawPath(shell, fill..color = Palette.pictureShell);
    final inner = Path()
      ..moveTo(150, 104)
      ..cubicTo(152, 78, 170, 62, 192, 62)
      ..cubicTo(214, 62, 232, 78, 234, 104);
    c.drawPath(
      inner,
      stroke
        ..color = Palette.picture
        ..strokeWidth = 3,
    );
    stroke.strokeWidth = 2.5;
    c
      ..drawLine(const Offset(192, 50), const Offset(192, 104), stroke)
      ..drawLine(const Offset(160, 70), const Offset(224, 98), stroke)
      ..drawLine(const Offset(224, 70), const Offset(160, 98), stroke);
    c.drawCircle(const Offset(262, 98), 7, fill..color = Palette.pictureSun);
    c.drawLine(
      const Offset(120, 106),
      const Offset(262, 106),
      stroke
        ..color = Palette.pictureDeep
        ..strokeWidth = 3,
    );
  }

  void _lamp(Canvas c, Paint fill, Paint stroke) {
    final bowl = Path()
      ..moveTo(160, 96)
      ..quadraticBezierTo(195, 122, 230, 96)
      ..close();
    c.drawPath(bowl, fill..color = Palette.pictureShell);
    final flame = Path()
      ..moveTo(195, 92)
      ..cubicTo(180, 76, 190, 58, 195, 46)
      ..cubicTo(200, 58, 210, 76, 195, 92)
      ..close();
    c.drawPath(flame, fill..color = Palette.pictureSun);
    c.drawCircle(
      const Offset(195, 70),
      34,
      fill..color = Palette.pictureSun.withValues(alpha: 0.12),
    );
  }

  void _ocean(Canvas c, Paint stroke) {
    stroke
      ..color = Palette.pictureShell
      ..strokeWidth = 3;
    for (var i = 0; i < 4; i++) {
      final y = 70.0 + i * 10;
      final p = Path()..moveTo(40.0 + i * 20, y);
      p.quadraticBezierTo(120, y - 12, 190, y + 30 - i * 4);
      c.drawPath(p, stroke);
    }
    c.drawLine(const Offset(190, 104), const Offset(380, 104), stroke);
  }

  void _symbol(Canvas c, Paint fill, Paint stroke) {
    // A simple stacked-stone mark: neutral, clearly a placeholder.
    c.drawOval(
      Rect.fromCenter(center: const Offset(195, 100), width: 90, height: 18),
      fill..color = Palette.pictureShell,
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(195, 84), width: 60, height: 16),
      fill..color = Palette.pictureShell.withValues(alpha: 0.8),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(195, 70), width: 34, height: 12),
      fill..color = Palette.pictureSun,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.motif != motif;
}
