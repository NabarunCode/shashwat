// SCRATCH ONLY (bleed test, never committed).
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

class Bleed {
  static bool on = false;
  static bool simple = false;
  static final window = ValueNotifier<Rect?>(null);
  static final asset = ValueNotifier<String?>(null);
}

class BleedWindow extends StatefulWidget {
  const BleedWindow({super.key, required this.height, required this.asset});
  final double height;
  final String? asset;
  @override
  State<BleedWindow> createState() => _BleedWindowState();
}

class _BleedWindowState extends State<BleedWindow> {
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) return;
      final r = box.localToGlobal(Offset.zero) & box.size;
      if (Bleed.window.value != r) Bleed.window.value = r;
      if (Bleed.asset.value != widget.asset) Bleed.asset.value = widget.asset;
    });
    return SizedBox(height: widget.height, width: double.infinity);
  }
}

class BleedBackdrop extends StatelessWidget {
  const BleedBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!Bleed.on) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final g = Palette.ground;
    return ListenableBuilder(
      listenable: Listenable.merge([Bleed.window, Bleed.asset]),
      builder: (context, _) {
        final r = Bleed.window.value;
        final a = Bleed.asset.value;
        final size = MediaQuery.sizeOf(context);
        return Stack(children: [
          Positioned.fill(child: ColoredBox(color: g)),
          if (r != null && a != null) ...[
            // Soft extension: the same picture, blurred, fading out.
            Positioned.fill(
              child: Opacity(
                opacity: 0.6,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Image.asset(a, fit: BoxFit.cover),
                ),
              ),
            ),
            // Sharp band: full width, from the top of the screen to just
            // under where the picture used to sit.
            Positioned(
              top: 0, left: 0, right: 0, height: r.bottom + 30,
              child: ShaderMask(
                shaderCallback: (b) => LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: const [Colors.white, Colors.white, Colors.transparent],
                  stops: [0, (r.bottom - 10) / b.height, 1],
                ).createShader(b),
                blendMode: BlendMode.dstIn,
                child: Image.asset(a, fit: BoxFit.cover,
                    alignment: const Alignment(0, 0.25)),
              ),
            ),
            if (dark) Positioned.fill(child: ColoredBox(color: Colors.black.withValues(alpha: 0.15))),
            // Scrim behind the header and verse heading, for readable text.
            Positioned(
              top: 0, left: 0, right: 0, height: r.top + 6,
              child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [g.withValues(alpha: 0.92), g.withValues(alpha: 0.78), g.withValues(alpha: 0)],
                stops: const [0, 0.75, 1],
              ))),
            ),
            // Translucent reading card under the text.
            Positioned(
              top: r.bottom + 4, left: 8, right: 8, bottom: 0,
              child: DecoratedBox(decoration: BoxDecoration(
                color: g.withValues(alpha: 0.86),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              )),
            ),
            Positioned.fill(child: IgnorePointer(child: CustomPaint(
              painter: DecorPainter(r, size, simple: Bleed.simple, dark: dark)))),
          ],
          child,
        ]);
      },
    );
  }
}

/// Lotus and leaves in the halftone palette, drawn in code (no asset).
class DecorPainter extends CustomPainter {
  DecorPainter(this.r, this.screen, {required this.simple, required this.dark});
  final Rect r;
  final Size screen;
  final bool simple, dark;

  static const teal = Color(0xFF5E8F8C), saffron = Color(0xFFD9A15A),
      ochre = Color(0xFFC08A3E), cream = Color(0xFFF3E9D6);

  void _dots(Canvas c, Path clip, Color col) {
    c.save();
    c.clipPath(clip);
    final b = clip.getBounds();
    final p = Paint()..color = col;
    for (var y = b.top; y < b.bottom; y += 3.2) {
      for (var x = b.left + ((y ~/ 3.2) % 2) * 1.6; x < b.right; x += 3.2) {
        c.drawCircle(Offset(x, y), 0.7, p);
      }
    }
    c.restore();
  }

  void lotus(Canvas c, Offset o, double s) {
    final fill = Paint();
    // Leaf pad under it.
    final pad = Path()..addOval(Rect.fromCenter(center: o + Offset(0, s * .38), width: s * 1.5, height: s * .42));
    c.drawPath(pad, fill..color = teal.withValues(alpha: .9));
    _dots(c, pad, const Color(0x33000000));
    for (final (ang, len, col) in [
      (-1.05, .62, ochre), (1.05, .62, ochre),
      (-.55, .78, saffron), (.55, .78, saffron), (0.0, .9, cream)
    ]) {
      c.save();
      c.translate(o.dx, o.dy + s * .3);
      c.rotate(ang);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-s * .2, -s * len * .5, 0, -s * len)
        ..quadraticBezierTo(s * .2, -s * len * .5, 0, 0);
      c.drawPath(petal, fill..color = col);
      _dots(c, petal, const Color(0x26000000));
      c.restore();
    }
  }

  void leaves(Canvas c, Offset o, double s, double dir) {
    final stem = Paint()..color = teal..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + dir * s * .5, o.dy - s * .3, o.dx + dir * s, o.dy - s * .9);
    c.drawPath(path, stem);
    for (final t in [0.3, 0.55, 0.8]) {
      final m = path.computeMetrics().first.getTangentForOffset(path.computeMetrics().first.length * t)!;
      for (final side in [-1.0, 1.0]) {
        c.save();
        c.translate(m.position.dx, m.position.dy);
        c.rotate(m.angle + side * 0.9 - math.pi / 2 * 0 );
        final leaf = Path()..moveTo(0, 0)..quadraticBezierTo(s * .12, -s * .1 * side, s * .26, 0)..quadraticBezierTo(s * .12, s * .02 * side, 0, 0);
        final p = Paint()..color = (side > 0 ? teal : const Color(0xFF7FA79F));
        c.drawPath(leaf, p);
        c.restore();
      }
    }
    // A small saffron bud at the tip.
    c.drawCircle(Offset(o.dx + dir * s, o.dy - s * .9), s * .07, Paint()..color = saffron);
  }

  @override
  void paint(Canvas c, Size size) {
    final s = simple ? 40.0 : 46.0;
    if (simple) {
      // Simple: only the two corners of the picture, never over text.
      lotus(c, Offset(r.left + s * .45, r.bottom - s * .5), s);
      leaves(c, Offset(r.right + 4, r.bottom - 2), s * 1.3, -1);
    } else {
      // Full: lotus on the right of the seam, leaves on the left edge.
      lotus(c, Offset(size.width - s * .75, r.bottom - s * .45), s);
      leaves(c, Offset(-2, r.bottom - 2), s * 1.4, 1);
    }
  }

  @override
  bool shouldRepaint(DecorPainter o) => o.r != r || o.simple != simple;
}
