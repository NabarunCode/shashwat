// TRIAL ONLY (2 Jan 2027): is Living Listen fast enough? Not part of the app.
//
// No shader: the ground is one picture on a small mesh, the figure a second
// small picture on top. That is two plain picture draws a frame, which every
// phone's graphics chip handles the same way as scrolling.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/services.dart';

/// How near the ground is at 33 heights down the picture, 0 far, 1 near.
/// Made once from the picture (Depth Anything v2 small).
const depthRows = <double>[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.008, 0.037, 0.095, 0.158, 0.224, 0.288, 0.352, 0.416, 0.481, 0.543, 0.602, 0.666, 0.73, 0.796, 0.862, 0.922, 0.954];

class LivingArt {
  LivingArt(this.ground, this.figure);
  final ui.Image ground, figure;

  static Future<ui.Image> _load(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<LivingArt> load() async => LivingArt(
    await _load('assets/trial/bg.webp'),
    await _load('assets/trial/fg.webp'),
  );
}

class LivingPainter extends CustomPainter {
  LivingPainter(this.art, this.seconds) : super(repaint: seconds);

  final LivingArt art;
  final Animation<double> seconds;

  static const _cols = 8;
  static final _rows = depthRows.length;
  // One row above the picture (its top edge drawn on up to the screen top).
  static final _pos = Float32List((_rows + 1) * (_cols + 1) * 2);
  static final _tex = Float32List((_rows + 1) * (_cols + 1) * 2);
  static final _idx = () {
    final l = <int>[];
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        final a = r * (_cols + 1) + c, b = a + _cols + 1;
        l.addAll([a, a + 1, b, a + 1, b + 1, b]);
      }
    }
    return Uint16List.fromList(l);
  }();

  // Where the figure was cut from the 1408 x 704 picture, and its depth.
  static const _fig = Rect.fromLTRB(600 / 1408, 190 / 704, 880 / 1408, 536 / 704);
  static const _figDepth = .46;

  static double _ease(double x) {
    final v = x.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final w = t * .42;
    final cx = .03 * math.sin(w), cy = .008 * math.cos(w * .8);
    final zoom = .05 + .10 * _ease((t - 3) / 18);
    final top = size.height * .027, ph = size.height * .683;
    // Picture position (0 to 1) at a depth, to the screen.
    double sx(double u, double d) =>
        ((u - .5 - cx * (d - .35)) / (1 - zoom * (.25 + d))) * ph * 2 +
        size.width / 2;
    double sy(double v, double d) =>
        ((v - .52 - cy * (d - .35)) / (1 - zoom * (.25 + d)) + .52) * ph + top;

    // Only the part of the picture the screen can show, plus a margin.
    final half = size.width / (ph * 4) + .03;
    var p = 0;
    for (var r = -1; r < _rows; r++) {
      final v = r < 0 ? -.2 : r / (_rows - 1);
      final d = r < 0 ? 0.0 : depthRows[r];
      for (var c = 0; c <= _cols; c++) {
        final u = .5 - half + 2 * half * c / _cols;
        _pos[p] = sx(u, d);
        _pos[p + 1] = sy(v, d);
        _tex[p] = u * art.ground.width;
        _tex[p + 1] = v * art.ground.height;
        p += 2;
      }
    }
    canvas.clipRect(Offset.zero & size);
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _pos,
      textureCoordinates: _tex,
      indices: _idx,
    );
    canvas.drawVertices(
      mesh,
      BlendMode.srcOver,
      Paint()
        ..shader = ui.ImageShader(
          art.ground,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.low,
        ),
    );
    mesh.dispose();
    canvas.drawImageRect(
      art.figure,
      Offset.zero &
          Size(art.figure.width.toDouble(), art.figure.height.toDouble()),
      Rect.fromLTRB(
        sx(_fig.left, _figDepth),
        sy(_fig.top, _figDepth),
        sx(_fig.right, _figDepth),
        sy(_fig.bottom, _figDepth),
      ),
      Paint()..filterQuality = FilterQuality.low,
    );
    final shade = Rect.fromLTRB(0, size.height * .46, size.width, size.height);
    const dark = Color(0xFF071C1F);
    canvas.drawRect(
      shade,
      Paint()
        ..shader = ui.Gradient.linear(
          shade.topCenter,
          shade.bottomCenter,
          [dark.withValues(alpha: 0), dark.withValues(alpha: .55), dark, dark],
          const [0, .26, .46, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(LivingPainter old) => old.art != art;
}
