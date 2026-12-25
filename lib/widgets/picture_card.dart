import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/card_images.dart';
import '../data/mural_images.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'bleed.dart';
import 'screen_shape.dart';
import 'verse_frame.dart';

/// Picture card. The 108 best-known verses show their hand-checked halftone
/// picture (D26, bundled in assets/cards). Other verses get a simple drawn
/// scene from their "picture.motif" until the chapter murals arrive, so
/// cards still look different from one another.
class PictureCard extends StatelessWidget {
  const PictureCard({
    super.key,
    required this.motif,
    this.seed,
    required this.semanticLabel,
    this.borderRadius = BorderRadius.zero,
    this.chapter,
  });

  /// Placeholder pictures take a light tint per chapter (18 hues), so cards
  /// from different chapters look different until real cards arrive (D23).
  final int? chapter;

  final String? motif;

  /// The verse id. Verses without a motif get a scene picked from it, so
  /// neighbouring cards look different.
  final String? seed;
  final String semanticLabel;

  /// Pictures are made at 2:1 (D26). The slot keeps that shape, so nothing
  /// is cut off; on wide screens (tablets) the height stops growing at
  /// [maxHeight] and the middle band of the picture shows. On short phones
  /// it also stays within a fifth of the screen height, so the meaning
  /// still shows without scrolling.
  static const aspect = 2.0;
  static const maxHeight = 280.0;
  static const maxScreenFraction = 0.2;

  /// Screens shorter than this (in dp) are "short": there, bigger text
  /// makes the picture smaller, so the meaning still starts above the fold
  /// (D29). At 1.75x text on a 640 dp phone the cap is about 11%.
  static const shortScreen = 720.0;

  /// The largest share of the screen height the picture may take.
  static double screenFraction(double screenHeight, double textScale) =>
      screenHeight < shortScreen && textScale > 1
      ? maxScreenFraction / textScale
      : maxScreenFraction;

  /// In dark mode the picture is dimmed a little, so a light card is not the
  /// brightest thing on a dark screen (D29).
  static const darkDim = 0.15;
  final BorderRadius borderRadius;

  /// The bundled picture of verse [id]: its own card, else its chapter's
  /// mural.
  static String? assetFor(String? id) => cardImageAsset(id) ?? muralAsset(id);

  /// On an upright tablet the picture runs across the full width (D109), so
  /// its slot is taller: 2:1 of the page, at most this share of the height.
  static const uprightFraction = 0.32;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final screenH = screen.height;
    final textScale =
        context
            .dependOnInheritedWidgetOfExactType<AppScope>()
            ?.notifier
            ?.textScale ??
        1.0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bleed = Bleed.maybeOf(context);
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: LayoutBuilder(
          builder: (context, box) => SizedBox(
            // Big text on a short phone: the slot folds away (D68).
            height: VerseFrame.compact(context)
                ? 0
                : ScreenShape.of(context) == ScreenShape.upright
                ? math.min(screen.width / aspect, screenH * uprightFraction)
                : math.min(
                    box.maxWidth / aspect,
                    math.min(
                      maxHeight,
                      screenH * screenFraction(screenH, textScale),
                    ),
                  ),
            width: double.infinity,
            child: switch ((bleed, assetFor(seed))) {
              // Full bleed (D63): the slot stays, the screen paints the picture.
              (_?, final asset?) => BleedWindow(asset: asset),
              _ => Stack(
                fit: StackFit.expand,
                children: [
                  if ((assetFor(seed)) case final asset?)
                    Image.asset(
                      asset,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          CustomPaint(painter: _ScenePainter(motif, seed)),
                    )
                  else ...[
                    CustomPaint(painter: _ScenePainter(motif, seed)),
                    if (chapter != null)
                      ColoredBox(
                        color: HSLColor.fromAHSL(
                          0.22,
                          (chapter! * 37) % 360.0,
                          0.6,
                          0.45,
                        ).toColor(),
                      ),
                  ],
                  if (dark)
                    ColoredBox(
                      key: const ValueKey('picture-dark-dim'),
                      color: Colors.black.withValues(alpha: darkDim),
                    ),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.motif, this.seed);
  final String? motif;
  final String? seed;

  /// Stable across runs and devices (String.hashCode is not guaranteed).
  static int _hash(String s) {
    var h = 0x811C9DC5;
    for (final c in s.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7FFFFFFF;
    }
    return h;
  }

  static const _generic = [
    'mountain',
    'river',
    'stars',
    'hills',
    'birds',
    'sunrise',
    'stones',
  ];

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

    final h = _hash(seed ?? motif ?? '');
    final scene = motif ?? _generic[h % _generic.length];

    // Sun (or moon for the night sky), moved per verse so cards differ even
    // before real art exists.
    final sunX = 40.0 + ((h ~/ 7) % 310);
    final sunY = 30.0 + ((h ~/ 13) % 18);
    if (scene != 'stars') {
      canvas.drawCircle(
        Offset(sunX, sunY),
        scene == 'sunrise' ? 28 : 18,
        fill..color = Palette.pictureSun.withValues(alpha: 0.9),
      );
    }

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

    switch (scene) {
      case 'tortoise':
        _tortoise(canvas, fill, stroke);
      case 'lamp':
        _lamp(canvas, fill, stroke);
      case 'ocean':
        _ocean(canvas, stroke);
      case 'chariot':
        _chariot(canvas, fill, stroke, h);
      case 'conch':
        _conch(canvas, fill, stroke);
      case 'bow':
        _bow(canvas, fill, stroke);
      case 'clothes':
        _clothes(canvas, fill, stroke);
      case 'boat':
        _boat(canvas, fill, stroke);
      case 'mirror':
        _mirror(canvas, fill, stroke);
      case 'fire':
        _fire(canvas, fill);
      case 'lotus':
        _lotus(canvas, fill, stroke);
      case 'wind':
        _wind(canvas, stroke);
      case 'tree':
        _tree(canvas, fill, stroke);
      case 'mountain':
        _mountain(canvas, fill, h);
      case 'river':
        _river(canvas, stroke, h);
      case 'stars':
        _stars(canvas, fill, h);
      case 'hills':
        _hills(canvas, fill, h);
      case 'birds':
        _birds(canvas, stroke, h);
      case 'sunrise':
        _sunrise(canvas, stroke, sunX, sunY);
      default: // 'stones'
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

  void _chariot(Canvas c, Paint fill, Paint stroke, int h) {
    // A chariot with a flag, seen side on; wheel spokes vary by verse.
    final x = 150.0 + (h % 60);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 40, 72, 80, 22),
        const Radius.circular(4),
      ),
      fill..color = Palette.pictureShell,
    );
    stroke
      ..color = Palette.pictureSun
      ..strokeWidth = 3;
    c.drawCircle(Offset(x, 98), 14, stroke);
    final spokes = 6 + h % 3 * 2;
    for (var i = 0; i < spokes; i++) {
      final a = i * math.pi * 2 / spokes;
      c.drawLine(
        Offset(x, 98),
        Offset(x + 14 * math.cos(a), 98 + 14 * math.sin(a)),
        stroke..strokeWidth = 1.5,
      );
    }
    c.drawLine(
      Offset(x + 30, 72),
      Offset(x + 30, 36),
      stroke
        ..color = Palette.pictureShell
        ..strokeWidth = 2.5,
    );
    final flag = Path()
      ..moveTo(x + 30, 36)
      ..lineTo(x + 58, 44)
      ..lineTo(x + 30, 52)
      ..close();
    c.drawPath(flag, fill..color = Palette.pictureSun);
    c.drawLine(
      Offset(x - 40, 82),
      Offset(x - 80, 92),
      stroke
        ..color = Palette.pictureShell
        ..strokeWidth = 2,
    );
  }

  void _conch(Canvas c, Paint fill, Paint stroke) {
    final shell = Path()
      ..moveTo(150, 96)
      ..cubicTo(150, 60, 210, 50, 240, 70)
      ..cubicTo(258, 82, 250, 100, 232, 102)
      ..cubicTo(205, 106, 170, 104, 150, 96)
      ..close();
    c.drawPath(shell, fill..color = Palette.pictureShell);
    stroke
      ..color = Palette.picture
      ..strokeWidth = 2.5;
    for (var i = 0; i < 3; i++) {
      final p = Path()
        ..moveTo(175.0 + i * 18, 98)
        ..quadraticBezierTo(185.0 + i * 18, 76, 205.0 + i * 14, 66);
      c.drawPath(p, stroke);
    }
    // Sound waves.
    stroke
      ..color = Palette.pictureSun
      ..strokeWidth = 2;
    for (var i = 1; i <= 3; i++) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(150, 90), radius: 10.0 * i + 6),
        math.pi * 0.7,
        math.pi * 0.6,
        false,
        stroke,
      );
    }
  }

  void _bow(Canvas c, Paint fill, Paint stroke) {
    // The bow laid down (1.47).
    final bow = Path()
      ..moveTo(110, 100)
      ..quadraticBezierTo(195, 60, 280, 100);
    c.drawPath(
      bow,
      stroke
        ..color = Palette.pictureSun
        ..strokeWidth = 4,
    );
    c.drawLine(
      const Offset(110, 100),
      const Offset(280, 100),
      stroke
        ..color = Palette.pictureShell
        ..strokeWidth = 1.5,
    );
    c.drawLine(
      const Offset(150, 104),
      const Offset(250, 94),
      stroke..strokeWidth = 2.5,
    );
  }

  void _clothes(Canvas c, Paint fill, Paint stroke) {
    // Old clothes set aside, new ones taken up (2.22).
    c.drawLine(
      const Offset(80, 48),
      const Offset(310, 48),
      stroke
        ..color = Palette.pictureShell
        ..strokeWidth = 2,
    );
    Path cloth(double x) => Path()
      ..moveTo(x, 48)
      ..lineTo(x + 50, 48)
      ..lineTo(x + 56, 96)
      ..lineTo(x - 6, 96)
      ..close();
    c.drawPath(
      cloth(120),
      fill..color = Palette.pictureShell.withValues(alpha: 0.35),
    );
    c.drawPath(cloth(220), fill..color = Palette.pictureSun);
  }

  void _boat(Canvas c, Paint fill, Paint stroke) {
    // A boat pushed by the wind (2.67).
    final hull = Path()
      ..moveTo(150, 100)
      ..lineTo(240, 100)
      ..lineTo(225, 112)
      ..lineTo(165, 112)
      ..close();
    c.drawPath(hull, fill..color = Palette.pictureShell);
    final sail = Path()
      ..moveTo(196, 98)
      ..lineTo(196, 50)
      ..quadraticBezierTo(232, 70, 236, 98)
      ..close();
    c.drawPath(sail, fill..color = Palette.pictureSun);
    _wind(c, stroke, top: 56, left: 60, length: 90);
  }

  void _mirror(Canvas c, Paint fill, Paint stroke) {
    // Fire covered by smoke, a mirror by dust (3.38).
    c.drawOval(
      Rect.fromCenter(center: const Offset(250, 74), width: 56, height: 70),
      fill..color = Palette.pictureShell,
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(250, 74), width: 44, height: 58),
      fill..color = Palette.pictureDeep.withValues(alpha: 0.7),
    );
    _fire(c, fill, x: 140, scale: 0.7);
    stroke
      ..color = Palette.pictureShell.withValues(alpha: 0.6)
      ..strokeWidth = 6;
    final smoke = Path()
      ..moveTo(140, 66)
      ..cubicTo(120, 50, 160, 40, 140, 24);
    c.drawPath(smoke, stroke);
  }

  void _fire(Canvas c, Paint fill, {double x = 195, double scale = 1}) {
    c.save();
    c.translate(x, 104);
    c.scale(scale);
    final outer = Path()
      ..moveTo(0, 0)
      ..cubicTo(-34, -10, -20, -50, 0, -70)
      ..cubicTo(20, -50, 34, -10, 0, 0)
      ..close();
    c.drawPath(outer, fill..color = Palette.pictureSun);
    final inner = Path()
      ..moveTo(0, 0)
      ..cubicTo(-14, -6, -8, -26, 0, -36)
      ..cubicTo(8, -26, 14, -6, 0, 0)
      ..close();
    c.drawPath(inner, fill..color = Palette.pictureShell);
    c.restore();
  }

  void _lotus(Canvas c, Paint fill, Paint stroke) {
    // A lotus leaf that water does not wet (5.10).
    c.drawOval(
      Rect.fromCenter(center: const Offset(195, 104), width: 150, height: 22),
      fill..color = Palette.pictureShell.withValues(alpha: 0.8),
    );
    for (final a in [-0.5, 0.0, 0.5]) {
      c.save();
      c.translate(195, 96);
      c.rotate(a);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-14, -26, 0, -44)
        ..quadraticBezierTo(14, -26, 0, 0)
        ..close();
      c.drawPath(petal, fill..color = Palette.pictureSun);
      c.restore();
    }
    for (final x in [160.0, 236.0]) {
      c.drawCircle(
        Offset(x, 102),
        3,
        fill..color = Palette.picture.withValues(alpha: 0.8),
      );
    }
  }

  void _wind(
    Canvas c,
    Paint stroke, {
    double top = 50,
    double left = 110,
    double length = 170,
  }) {
    stroke
      ..color = Palette.pictureShell
      ..strokeWidth = 3;
    for (var i = 0; i < 3; i++) {
      final y = top + i * 18;
      final x = left + i * 16;
      final p = Path()
        ..moveTo(x, y)
        ..lineTo(x + length - i * 30, y)
        ..arcToPoint(
          Offset(x + length - i * 30, y - 12),
          radius: const Radius.circular(6),
          clockwise: false,
        );
      c.drawPath(p, stroke);
    }
  }

  void _tree(Canvas c, Paint fill, Paint stroke) {
    // The tree with roots above and branches below (15.1).
    stroke
      ..color = Palette.pictureShell
      ..strokeWidth = 3;
    c.drawLine(const Offset(195, 30), const Offset(195, 96), stroke);
    for (final dx in [-50.0, -26.0, 26.0, 50.0]) {
      final roots = Path()
        ..moveTo(195, 40)
        ..quadraticBezierTo(195 + dx / 2, 30, 195 + dx, 22);
      c.drawPath(roots, stroke);
    }
    for (final (dx, dy) in [(-60.0, 70.0), (60.0, 70.0), (-36.0, 92.0)]) {
      c.drawCircle(
        Offset(195 + dx, dy),
        18,
        fill..color = Palette.pictureSun.withValues(alpha: 0.85),
      );
    }
    c.drawCircle(
      const Offset(230, 94),
      16,
      fill..color = Palette.pictureSun.withValues(alpha: 0.85),
    );
  }

  void _mountain(Canvas c, Paint fill, int h) {
    final peak = 120.0 + (h % 150);
    final m = Path()
      ..moveTo(peak - 110, 112)
      ..lineTo(peak, 44)
      ..lineTo(peak + 110, 112)
      ..close();
    c.drawPath(m, fill..color = Palette.pictureShell.withValues(alpha: 0.85));
    final snow = Path()
      ..moveTo(peak - 22, 58)
      ..lineTo(peak, 44)
      ..lineTo(peak + 22, 58)
      ..close();
    c.drawPath(snow, fill..color = Palette.pictureSun.withValues(alpha: 0.9));
  }

  void _river(Canvas c, Paint stroke, int h) {
    stroke
      ..color = Palette.pictureShell
      ..strokeWidth = 5;
    final bend = (h % 80) - 40.0;
    final p = Path()
      ..moveTo(195 + bend, 58)
      ..cubicTo(140, 74, 260, 88, 195 - bend, 112);
    c.drawPath(p, stroke);
    stroke
      ..color = Palette.pictureShell.withValues(alpha: 0.5)
      ..strokeWidth = 2;
    c.drawLine(const Offset(40, 58), const Offset(350, 58), stroke);
  }

  void _stars(Canvas c, Paint fill, int h) {
    c.drawCircle(
      Offset(300 - (h % 200).toDouble(), 40),
      14,
      fill..color = Palette.pictureShell,
    );
    var r = h;
    for (var i = 0; i < 14; i++) {
      r = (r * 1103515245 + 12345) & 0x7FFFFFFF;
      final x = 20.0 + r % 350;
      final y = 24.0 + (r ~/ 350) % 70;
      c.drawCircle(
        Offset(x, y),
        1.5 + i % 2,
        fill..color = Palette.pictureSun.withValues(alpha: 0.9),
      );
    }
  }

  void _hills(Canvas c, Paint fill, int h) {
    final shift = (h % 100).toDouble();
    for (var i = 0; i < 3; i++) {
      final x = shift + i * 120.0;
      final hill = Path()
        ..moveTo(x - 90, 112)
        ..quadraticBezierTo(x, 40.0 + i * 12, x + 90, 112)
        ..close();
      c.drawPath(
        hill,
        fill..color = Palette.pictureShell.withValues(alpha: 0.4 + i * 0.2),
      );
    }
  }

  void _birds(Canvas c, Paint stroke, int h) {
    stroke
      ..color = Palette.pictureShell
      ..strokeWidth = 2.5;
    var r = h;
    for (var i = 0; i < 5; i++) {
      r = (r * 1103515245 + 12345) & 0x7FFFFFFF;
      final x = 110.0 + i * 36 + r % 20;
      final y = 50.0 + (r ~/ 20) % 36;
      final p = Path()
        ..moveTo(x - 10, y)
        ..quadraticBezierTo(x - 5, y - 7, x, y)
        ..quadraticBezierTo(x + 5, y - 7, x + 10, y);
      c.drawPath(p, stroke);
    }
  }

  void _sunrise(Canvas c, Paint stroke, double x, double y) {
    stroke
      ..color = Palette.pictureSun.withValues(alpha: 0.7)
      ..strokeWidth = 2.5;
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      c.drawLine(
        Offset(x + 36 * math.cos(a), y + 36 * math.sin(a)),
        Offset(x + 50 * math.cos(a), y + 50 * math.sin(a)),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.motif != motif || old.seed != seed;
}
