import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// How near each part of a picture is, for the whole-screen picture while
/// Listen plays (D123). Made once per picture by tools/living/ and bundled as
/// assets/living/living.json; every picture was looked at by eye.
class LivingDepth {
  LivingDepth._(Map<String, dynamic> j)
    : grid = Float32List.fromList([
        for (final c in (j['g'] as String).codeUnits)
          (c < 58 ? c - 48 : c - 87) / 35,
      ]),
      centre = (j['u'] as num).toDouble(),
      pivot = (j['p'] as num).toDouble(),
      lightTop = j['l'] == 1,
      box = j['b'] == null
          ? null
          : ui.Rect.fromLTRB(
              (j['b'][0] as num).toDouble(),
              (j['b'][1] as num).toDouble(),
              (j['b'][2] as num).toDouble(),
              (j['b'][3] as num).toDouble(),
            ),
      figure = ((j['d'] ?? 0) as num).toDouble();

  static const cols = 24, rows = 16;

  /// 0 far, 1 near, at the corners of a [cols] by [rows] grid.
  final Float32List grid;

  /// The subject's middle, left to right (0 to 1): the middle of the screen.
  final double centre;

  /// The depth that stays still while the rest drifts around it.
  final double pivot;

  /// The top of the picture is light, so the status bar needs dark icons.
  final bool lightTop;

  /// Where the subject was cut out, in the picture's pixels, and its depth.
  final ui.Rect? box;
  final double figure;

  static Future<Map<String, LivingDepth>>? _all;

  static String nameOf(String asset) {
    final file = asset.split('/').last;
    return file.substring(0, file.lastIndexOf('.'));
  }

  /// Read on the first Listen, never at the app's start.
  static Future<LivingDepth?> of(String asset) async {
    final all = await (_all ??= rootBundle
        .loadString('assets/living/living.json')
        .then(
          (s) => {
            for (final e in (jsonDecode(s) as Map<String, dynamic>).entries)
              e.key: LivingDepth._(e.value as Map<String, dynamic>),
          },
        ));
    return all[nameOf(asset)];
  }
}

/// One verse's picture, ready to move: the ground, and a clear subject as a
/// layer of its own.
class LivingArt {
  LivingArt._(this.asset, this.depth, this.ground, this.subject);

  final String asset;
  final LivingDepth depth;
  final ui.Image ground;
  final ui.Image? subject;

  static Future<ui.Image> _load(String path) async {
    final codec = await ui.instantiateImageCodecFromBuffer(
      await rootBundle.loadBuffer(path),
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    return image;
  }

  /// Null when the picture has no depth or can't be read: Listen then keeps
  /// its normal screen.
  static Future<LivingArt?> load(String asset) async {
    try {
      final depth = await LivingDepth.of(asset);
      if (depth == null) return null;
      final picture = await _load(asset);
      final box = depth.box;
      if (box == null) return LivingArt._(asset, depth, picture, null);
      final name = 'assets/living/${LivingDepth.nameOf(asset)}';
      final behind = await _load('$name.bg.webp');
      final subject = await _load('$name.fg.webp');
      // The ground without its subject, drawn once into one picture.
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawImage(picture, ui.Offset.zero, ui.Paint())
        ..drawImage(behind, box.topLeft, ui.Paint());
      final drawn = recorder.endRecording();
      final ground = await drawn.toImage(picture.width, picture.height);
      drawn.dispose();
      picture.dispose();
      behind.dispose();
      return LivingArt._(asset, depth, ground, subject);
    } on Object {
      return null;
    }
  }

  void dispose() {
    ground.dispose();
    subject?.dispose();
  }
}

/// Where the picture ends and the words begin on a screen of [size]. With
/// [big] text the picture gives the words more room (as on the verse
/// screen, D68).
({double height, double end}) livingLayout(ui.Size size, {bool big = false}) {
  final height = math.max(
    math.min(size.height * (big ? 0.54 : 0.683), size.width * 1.3),
    // Wide screens: the picture still reaches both sides.
    size.width * 0.58,
  );
  return (
    height: height,
    end: math.min(height, size.height * (big ? 0.54 : 0.72)),
  );
}

/// Draws the picture as if seen by someone swaying a little and slowly
/// coming nearer: what is near moves more than what is far (D123).
///
/// No shader: one picture on a small mesh, the subject as a second picture on
/// top, and a soft edge. That is less work per frame than a verse swipe.
class LivingPainter extends CustomPainter {
  LivingPainter({
    required this.art,
    required this.seconds,
    required this.since,
    required this.groundColor,
    this.big = false,
  }) : super(repaint: seconds);

  final LivingArt art;
  final ui.Color groundColor;
  final bool big;

  /// Seconds since the whole screen opened, and when this picture came.
  final ValueNotifier<double> seconds;
  final double since;

  static const _cols = LivingDepth.cols, _rows = LivingDepth.rows;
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

  static double _ease(double x) {
    final v = x.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final layout = livingLayout(size, big: big);
    final ph = layout.height, end = layout.end, w = size.width;
    final t = seconds.value - since;
    final sway = t * 0.42;
    final cx = 0.03 * math.sin(sway), cy = 0.006 * math.cos(sway * 0.8);
    final zoom = 0.05 + 0.10 * _ease((t - 3) / 18);
    final d0 = art.depth;
    final margin = w / (ph * 4) + 0.03;
    final u0 = margin >= 0.5
        ? 0.5
        : d0.centre.clamp(margin, 1 - margin).toDouble();
    const v0 = 0.52;
    final p = d0.pivot;
    double sx(double u, double d) =>
        (u - u0 - cx * (d - p)) / (1 - zoom * (0.25 + d)) * ph * 2 + w / 2;
    double sy(double v, double d) =>
        ((v - v0 - cy * (d - p)) / (1 - zoom * (0.25 + d)) + v0) * ph;

    final iw = art.ground.width.toDouble(), ih = art.ground.height.toDouble();
    var i = 0, g = 0;
    for (var r = 0; r <= _rows; r++) {
      final v = r / _rows;
      for (var c = 0; c <= _cols; c++) {
        final u = c / _cols, d = d0.grid[g++];
        _pos[i] = sx(u, d);
        _pos[i + 1] = sy(v, d);
        _tex[i] = u * iw;
        _tex[i + 1] = v * ih;
        i += 2;
      }
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final mesh = ui.Vertices.raw(
      ui.VertexMode.triangles,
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
    final subject = art.subject, box = d0.box;
    if (subject != null && box != null) {
      canvas.drawImageRect(
        subject,
        Offset.zero & Size(box.width, box.height),
        Rect.fromLTRB(
          sx(box.left / iw, d0.figure),
          sy(box.top / ih, d0.figure),
          sx(box.right / iw, d0.figure),
          sy(box.bottom / ih, d0.figure),
        ),
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    // The picture melts into the ground the words stand on.
    final shade = Rect.fromLTRB(0, end * 0.67, w, end * 0.99);
    canvas
      ..drawRect(
        shade,
        Paint()
          ..shader = ui.Gradient.linear(
            shade.topCenter,
            shade.bottomCenter,
            [
              groundColor.withValues(alpha: 0),
              groundColor.withValues(alpha: 0.55),
              groundColor,
            ],
            const [0, 0.56, 1],
          ),
      )
      ..drawRect(
        Rect.fromLTRB(0, shade.bottom - 0.5, w, size.height),
        Paint()..color = groundColor,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(LivingPainter old) =>
      old.art != art ||
      old.groundColor != groundColor ||
      old.since != since ||
      old.big != big;
}
