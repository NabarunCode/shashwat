import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/picture_crops.dart';
import '../theme.dart';
import 'screen_shape.dart';
import 'swipe_effect.dart';

/// Full-bleed pictures (D63). The verse's own bundled picture runs edge to
/// edge, from the top of the screen down to where its 2:1 slot sits; below
/// it a tiny, soft copy of the same picture glows through a see-through
/// reading card. The slot itself ([BleedWindow]) stays the same size, so
/// layout and locked sizes do not move.
///
/// The backdrop paints every visible window at the window's current place
/// on screen, read at paint time, so the picture moves with a swipe, a
/// slide or a scroll in the same frame. Scrolling moves the picture up at
/// half speed and fades it out; with "Remove animations" it just scrolls
/// with the page.
///
/// Never more than [maxUpscale] times the picture's own pixels on any
/// screen (no visible pixels on sharp phones or tablets): past that the
/// sharp band stops growing and fades into the soft copy instead.
class Bleed {
  /// Largest enlargement of the 1408 x 704 pictures, in physical pixels.
  static const maxUpscale = 1.5;

  /// How far the sharp picture runs past the slot's bottom before fading.
  static const tail = 30.0;

  /// Reading card under the text: ground colour, this opaque. Light mode
  /// needs more, so saffron and teal text keep 4.5:1 even over a black
  /// pixel (test/bleed_test.dart).
  static double cardAlpha(bool dark) => dark ? 0.86 : 0.93;

  /// Behind the header and verse heading: ground this opaque, so their
  /// text keeps at least 4.5:1 contrast over any picture (checked in
  /// test/bleed_test.dart).
  static double scrimAlpha(bool dark) => dark ? 0.88 : 0.93;

  /// The same behind the header once the page has scrolled (D106): this
  /// see-through, plus [poolAlpha] behind the name and date alone.
  static double bandAlpha(bool dark) => dark ? 0.6 : 0.65;

  /// Strong enough, with [bandAlpha] under it, that the name and date keep
  /// 4.5:1 over the pictures (182 measured, D106).
  static double poolAlpha(bool dark) => dark ? 0.5 : 0.88;

  /// The sharp band's size on a page [pageWidth] wide whose slot ends
  /// [needed] dp from the top, for a picture of [imageW] x [imageH] pixels
  /// on a screen with [dpr]. Never enlarged past [maxUpscale].
  static Size band({
    required double pageWidth,
    required double needed,
    required int imageW,
    required int imageH,
    required double dpr,
  }) => Size(
    math.min(pageWidth, imageW * maxUpscale / dpr),
    math.min(needed, imageH * maxUpscale / dpr),
  );

  /// How much the picture is enlarged when it covers [band], in physical
  /// pixels (above 1 = enlarged).
  static double upscale(Size band, int imageW, int imageH, double dpr) =>
      math.max(band.width * dpr / imageW, band.height * dpr / imageH);

  /// On a tablet held sideways the picture has its own half (D109). Its
  /// sharp part is at most this tall for the half's width, so a tall half
  /// never cuts the 2:1 picture down to a sliver; its sky fills the rest.
  static const paneAspect = 0.92;

  /// Height of the sharp picture in a half of [pane] size.
  static double paneBand(Size pane, int imageH, double dpr) => math.min(
    pane.height,
    math.min(pane.width * paneAspect, imageH * maxUpscale / dpr),
  );

  /// Soft copy of the picture behind everything, this strong.
  static const glowAlpha = 0.6;

  /// Faded bands baked so far, all windows (test/bleed_test.dart checks a
  /// slide or scroll bakes nothing new).
  @visibleForTesting
  static int debugBakes = 0;

  /// Width of pictures the last backdrop frame drew, summed over pages
  /// (tests): never more than the screen's width, as sheets lie over one
  /// another and each is drawn only where it shows (D81).
  static double debugPaintedWidth = 0;

  /// Pages whose picture the last backdrop frame drew (tests).
  static int debugPaintedPages = 0;

  /// Scroll moves the picture at this share of the scroll speed (D63).
  static const parallax = 0.5;

  static BleedController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BleedScope>()?.controller;
}

class BleedController extends ChangeNotifier {
  final Set<_RenderWindow> _windows = {};

  /// The half of the screen the pictures have to themselves (D109).
  _RenderPane? _pane;
  void repaint() => notifyListeners();
  void _add(_RenderWindow w) {
    _windows.add(w);
    notifyListeners();
  }

  void _remove(_RenderWindow w) {
    _windows.remove(w);
    notifyListeners();
  }
}

class _BleedScope extends InheritedWidget {
  const _BleedScope({required this.controller, required super.child});
  final BleedController controller;
  @override
  bool updateShouldNotify(_BleedScope old) => old.controller != controller;
}

/// Wrap a whole screen (its Scaffold, made transparent) in this.
class BleedBackdrop extends StatefulWidget {
  const BleedBackdrop({super.key, this.enabled = true, required this.child});
  final Widget child;

  /// Off: plain ground, no picture (a tab that is kept but not shown).
  final bool enabled;
  @override
  State<BleedBackdrop> createState() => _BleedBackdropState();
}

class _BleedBackdropState extends State<BleedBackdrop> {
  final _controller = BleedController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paint = _BleedPaint(
      controller: _controller,
      ground: Palette.ground,
      dark: dark,
      dpr: MediaQuery.devicePixelRatioOf(context),
      reduce: reduceMotion(context),
      enabled: widget.enabled,
    );
    return _BleedScope(
      controller: _controller,
      child: NotificationListener<ScrollNotification>(
        onNotification: (_) {
          _controller.repaint();
          return false;
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: dark
                  // The picture is dimmed a little in dark mode (D29).
                  ? KeyedSubtree(
                      key: const ValueKey('picture-dark-dim'),
                      child: paint,
                    )
                  : paint,
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// The picture's slot, left see-through: the backdrop paints the picture.
class BleedWindow extends StatefulWidget {
  const BleedWindow({super.key, required this.asset});
  final String asset;
  @override
  State<BleedWindow> createState() => _BleedWindowState();
}

class _BleedWindowState extends State<BleedWindow> {
  ImageStream? _full, _soft;
  ImageStreamListener? _fullL, _softL;
  ui.Image? fullImage, softImage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(BleedWindow old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) _resolve();
  }

  void _resolve() {
    final config = createLocalImageConfiguration(context);
    final full = AssetImage(widget.asset).resolve(config);
    // A 32 px copy, stretched: soft for free, no blur filter to run.
    final soft = ResizeImage(
      AssetImage(widget.asset),
      width: 32,
    ).resolve(config);
    if (full.key != _full?.key) {
      if (_fullL != null) _full?.removeListener(_fullL!);
      _full = full;
      full.addListener(
        _fullL = ImageStreamListener((info, _) {
          if (mounted) setState(() => fullImage = info.image);
        }),
      );
    }
    if (soft.key != _soft?.key) {
      if (_softL != null) _soft?.removeListener(_softL!);
      _soft = soft;
      soft.addListener(
        _softL = ImageStreamListener((info, _) {
          if (mounted) setState(() => softImage = info.image);
        }),
      );
    }
  }

  @override
  void dispose() {
    if (_fullL != null) _full?.removeListener(_fullL!);
    if (_softL != null) _soft?.removeListener(_softL!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Window(
    controller: Bleed.maybeOf(context),
    full: fullImage,
    soft: softImage,
    // Phones show the chapter murals at the size they had there before the
    // sharper tablet copies came (D109).
    phoneHeight:
        widget.asset.contains('/murals/') && !ScreenShape.of(context).tablet
        ? 512
        : null,
    crop: ScreenShape.of(context).tablet ? pictureCrop(widget.asset) : 0,
    fullWidth: ScreenShape.of(context) == ScreenShape.upright,
    scroll: Scrollable.maybeOf(context)?.position,
  );
}

class _Window extends LeafRenderObjectWidget {
  const _Window({
    required this.controller,
    required this.full,
    required this.soft,
    required this.scroll,
    required this.phoneHeight,
    required this.crop,
    required this.fullWidth,
  });
  final BleedController? controller;
  final ui.Image? full, soft;
  final int? phoneHeight;
  final double crop;
  final bool fullWidth;
  final ScrollPosition? scroll;

  @override
  _RenderWindow createRenderObject(BuildContext context) => _RenderWindow()
    ..controller = controller
    ..full = full
    ..soft = soft
    ..phoneHeight = phoneHeight
    ..crop = crop
    ..fullWidth = fullWidth
    ..scroll = scroll;

  @override
  void updateRenderObject(BuildContext context, _RenderWindow r) => r
    ..controller = controller
    ..full = full
    ..soft = soft
    ..phoneHeight = phoneHeight
    ..crop = crop
    ..fullWidth = fullWidth
    ..scroll = scroll;
}

class _RenderWindow extends RenderBox {
  BleedController? _controller;
  set controller(BleedController? c) {
    if (c == _controller) return;
    if (attached) _controller?._remove(this);
    _controller = c;
    if (attached) _controller?._add(this);
  }

  ui.Image? _full, _soft;
  set full(ui.Image? i) {
    if (i == _full) return;
    _full = i;
    _controller?.repaint();
  }

  set soft(ui.Image? i) {
    if (i == _soft) return;
    _soft = i;
    _controller?.repaint();
  }

  ScrollPosition? scroll;

  /// The picture counts as this many pixels tall (and twice as wide) for
  /// [Bleed.maxUpscale]; null: its own size.
  int? phoneHeight;

  /// Where its subject stands (see [pictureCrop]).
  double crop = 0;

  /// The text under it has the page's full width (an upright tablet).
  bool fullWidth = false;

  // The faded sharp band, baked once (see [_bake]).
  ui.Image? _baked;
  Object? _bakedFor;
  Object? _paneFor;
  Size? _lastBand;

  /// [full] drawn to fill a [band]-sized box, its bottom (and top and
  /// sides, when they are on screen) faded out, as one image at the
  /// screen's own pixels. Made again only when the picture or size changes.
  ui.Image _bake(
    ui.Image full,
    Size band,
    double dpr, {
    required bool topFade,
    required bool sideFade,
  }) {
    _paneFor = null;
    final key = (full, band, dpr, topFade, sideFade);
    final last = _lastBand;
    _lastBand = band;
    if (_baked != null && _bakedFor != null && key != _bakedFor) {
      final (f, b, d, t, s) =
          _bakedFor! as (ui.Image, Size, double, bool, bool);
      // Mid-slide the page shrinks a little (SwipePageEffect), so the band
      // changes size every frame: stretch the last bake meanwhile, and bake
      // again only once the size holds still (the next frame is asked for,
      // so a resting page always ends up sharp, one to one).
      if (f == full &&
          d == dpr &&
          t == topFade &&
          s == sideFade &&
          band != last) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _controller?.repaint(),
        );
        return _baked!;
      }
    }
    if (_baked != null && key == _bakedFor) return _baked!;
    final rect = Offset.zero & band;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder)..scale(dpr);
    c.saveLayer(rect, Paint());
    paintImage(
      canvas: c,
      rect: rect,
      image: full,
      fit: BoxFit.cover,
      alignment: Alignment(crop, 0.25),
      filterQuality: FilterQuality.medium,
    );
    void mask(Alignment from, Alignment to, double edge, double length) {
      if (length <= 0) return;
      final stop = (edge / length).clamp(0.0, 1.0);
      c.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            begin: from,
            end: to,
            colors: const [Color(0x00000000), Color(0xFF000000)],
            stops: [0, stop],
          ).createShader(rect),
      );
    }

    mask(Alignment.bottomCenter, Alignment.topCenter, 40, band.height);
    if (topFade) {
      mask(Alignment.topCenter, Alignment.bottomCenter, 48, band.height);
    }
    if (sideFade) {
      mask(Alignment.centerLeft, Alignment.centerRight, 64, band.width);
      mask(Alignment.centerRight, Alignment.centerLeft, 64, band.width);
    }
    c.restore();
    final picture = recorder.endRecording();
    _baked?.dispose();
    _baked = picture.toImageSync(
      math.max(1, (band.width * dpr).round()),
      math.max(1, (band.height * dpr).round()),
    );
    picture.dispose();
    _bakedFor = key;
    Bleed.debugBakes++;
    return _baked!;
  }

  /// The picture for its own half of the screen (D109), [pane] in size: the
  /// sharp picture stands at the bottom, and its top edge, stretched soft,
  /// goes on above it as sky. Baked once, like [_bake].
  ui.Image _bakePane(ui.Image full, ui.Image soft, Size pane, double dpr) {
    final key = (full, soft, pane, dpr, crop);
    if (_baked != null && key == _paneFor) return _baked!;
    final h = Bleed.paneBand(pane, full.height, dpr);
    final band = Rect.fromLTWH(0, pane.height - h, pane.width, h);
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder)..scale(dpr);
    if (band.top > 0) {
      // The part of the picture that shows, as a share of its width.
      final share = math.min(1.0, pane.width / h * full.height / full.width);
      final left = (1 - share) * (crop + 1) / 2;
      // Its top edge, two soft rows, over the space above and under the
      // picture's fade.
      c.drawImageRect(
        soft,
        Rect.fromLTWH(left * soft.width, 0, share * soft.width, 2),
        Rect.fromLTWH(0, 0, pane.width, band.top + h * 0.2),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    c.saveLayer(band, Paint());
    paintImage(
      canvas: c,
      rect: band,
      image: full,
      fit: BoxFit.cover,
      alignment: Alignment(crop, 0.25),
      filterQuality: FilterQuality.medium,
    );
    if (band.top > 0) {
      c.drawRect(
        band,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
            stops: [0, 0.16],
          ).createShader(band),
      );
    }
    c.restore();
    final picture = recorder.endRecording();
    _baked?.dispose();
    _baked = picture.toImageSync(
      math.max(1, (pane.width * dpr).round()),
      math.max(1, (pane.height * dpr).round()),
    );
    picture.dispose();
    _bakedFor = null;
    _paneFor = key;
    Bleed.debugBakes++;
    return _baked!;
  }

  @override
  void dispose() {
    _baked?.dispose();
    _baked = null;
    super.dispose();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller?._add(this);
  }

  @override
  void detach() {
    _controller?._remove(this);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() => _controller?.repaint();
}

/// The place the pictures have to themselves on a tablet held sideways
/// (D109); the backdrop paints them there.
class BleedPane extends LeafRenderObjectWidget {
  const BleedPane({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _RenderPane createRenderObject(BuildContext context) =>
      _RenderPane()..controller = Bleed.maybeOf(context);

  @override
  void updateRenderObject(
    BuildContext context,
    // ignore: library_private_types_in_public_api
    _RenderPane renderObject,
  ) => renderObject.controller = Bleed.maybeOf(context);
}

class _RenderPane extends RenderBox {
  BleedController? _controller;
  set controller(BleedController? c) {
    if (c == _controller) return;
    if (attached) _leave();
    _controller = c;
    if (attached) _join();
  }

  void _join() {
    _controller?._pane = this;
    _controller?.repaint();
  }

  void _leave() {
    if (_controller?._pane != this) return;
    _controller!._pane = null;
    _controller!.repaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _join();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() => _controller?.repaint();
}

class _BleedPaint extends LeafRenderObjectWidget {
  const _BleedPaint({
    required this.controller,
    required this.ground,
    required this.dark,
    required this.dpr,
    required this.reduce,
    required this.enabled,
  });
  final BleedController controller;
  final Color ground;
  final bool dark, reduce, enabled;
  final double dpr;

  @override
  _RenderBleed createRenderObject(BuildContext context) =>
      _RenderBleed(controller)..set(ground, dark, dpr, reduce, enabled);

  @override
  void updateRenderObject(BuildContext context, _RenderBleed r) =>
      r.set(ground, dark, dpr, reduce, enabled);
}

class _RenderBleed extends RenderBox {
  _RenderBleed(this.controller);
  final BleedController controller;
  Color ground = const Color(0xFF000000);
  bool dark = false, reduce = false, enabled = true;
  double dpr = 1;

  void set(Color g, bool d, double p, bool r, bool e) {
    enabled = e;
    ground = g;
    dark = d;
    dpr = p;
    reduce = r;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    controller.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    controller.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get isRepaintBoundary => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    final screen = Offset.zero & size;
    canvas.drawRect(screen, Paint()..color = ground);
    final pane = controller._pane;
    if (enabled && pane != null && pane.attached && pane.hasSize) {
      _paintPane(canvas, pane);
    } else if (enabled) {
      // Pages lie like sheets (D81): the one further right is on top. Paint
      // them left to right, each only up to where the next one begins, so
      // nothing is drawn twice and the sheet on top hides the one below.
      final lefts = <_RenderWindow, double>{};
      for (final w in controller._windows) {
        final l = _pageLeft(w);
        if (l != null) lefts[w] = l;
      }
      final ws = lefts.keys.toList()
        ..sort((a, b) => lefts[a]!.compareTo(lefts[b]!));
      Bleed.debugPaintedWidth = 0;
      Bleed.debugPaintedPages = 0;
      for (var i = 0; i < ws.length; i++) {
        final left = lefts[ws[i]]!;
        final next = i + 1 < ws.length ? lefts[ws[i + 1]]! : double.infinity;
        // Only a page truly to the right cuts this one off (two windows at
        // the same place, such as a kept tab, keep painting as before).
        final right = next > left + 1 ? next : double.infinity;
        if (right <= 0) continue;
        if (left < size.width) {
          Bleed.debugPaintedPages++;
          Bleed.debugPaintedWidth +=
              math.min(right, size.width) - math.max(left, 0.0);
        }
        canvas.save();
        if (right.isFinite) {
          canvas.clipRect(Rect.fromLTRB(left, 0, right, size.height));
        }
        _maybePaint(canvas, ws[i], screen);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// The pictures on a tablet held sideways (D109): each in the left half,
  /// at the place its page has in the right half, so picture and text turn
  /// as one. They lie on top of one another like the pages (D81).
  void _paintPane(Canvas canvas, _RenderPane pane) {
    final Rect half;
    try {
      half = MatrixUtils.transformRect(
        pane.getTransformTo(this),
        Offset.zero & pane.size,
      );
    } catch (_) {
      return; // On another route.
    }
    final box = Rect.fromLTRB(half.left, 0, half.right, size.height);
    final pageWidth = size.width - half.right;
    if (box.isEmpty || pageWidth <= 0) return;
    final lefts = <_RenderWindow, double>{};
    for (final w in controller._windows) {
      if (w._full == null || w._soft == null) continue;
      final l = _pageLeft(w);
      if (l == null) continue;
      // [_pageLeft] is for a page as wide as the screen.
      final share = (l + size.width / 2 - half.right) / pageWidth - 0.5;
      if (share > -1 && share < 1) lefts[w] = box.left + share * box.width;
    }
    final ws = lefts.keys.toList()
      ..sort((a, b) => lefts[a]!.compareTo(lefts[b]!));
    Bleed.debugPaintedWidth = 0;
    Bleed.debugPaintedPages = 0;
    canvas.save();
    canvas.clipRect(box);
    for (var i = 0; i < ws.length; i++) {
      final w = ws[i];
      final left = lefts[w]!;
      final right = i + 1 < ws.length
          ? math.min(lefts[ws[i + 1]]!, box.right)
          : box.right;
      final shown = Rect.fromLTRB(
        math.max(left, box.left),
        0,
        right,
        size.height,
      );
      if (shown.width <= 0) continue;
      Bleed.debugPaintedPages++;
      Bleed.debugPaintedWidth += shown.width;
      final baked = w._bakePane(w._full!, w._soft!, box.size, dpr);
      canvas.save();
      canvas.clipRect(shown);
      canvas.drawImageRect(
        baked,
        Offset.zero & Size(baked.width.toDouble(), baked.height.toDouble()),
        Rect.fromLTWH(
          (left * dpr).roundToDouble() / dpr,
          0,
          baked.width / dpr,
          baked.height / dpr,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      );
      if (i + 1 < ws.length && right < box.right) {
        // The soft shadow of the picture laid on top (D81).
        final edge = Rect.fromLTRB(
          right - swipeShadowWidth,
          0,
          right,
          size.height,
        );
        canvas.drawRect(
          edge,
          Paint()
            ..shader = LinearGradient(
              colors: dark
                  ? const [Color(0x00000000), Color(0x80000000)]
                  : const [Color(0x00000000), Color(0x47000000)],
            ).createShader(edge),
        );
      }
      canvas.restore();
    }
    if (dark && ws.isNotEmpty) {
      canvas.drawRect(box, Paint()..color = const Color(0x26000000));
    }
    canvas.restore();
  }

  /// Left edge of the page holding window [w], on this backdrop; null when
  /// it cannot be placed (not laid out, or on another route).
  double? _pageLeft(_RenderWindow w) {
    if (!w.attached || !w.hasSize || w._full == null) return null;
    try {
      final r = MatrixUtils.transformRect(
        w.getTransformTo(this),
        Offset.zero & w.size,
      );
      return r.center.dx - size.width / 2;
    } catch (_) {
      return null;
    }
  }

  void _maybePaint(Canvas canvas, _RenderWindow w, Rect screen) {
    if (!w.attached || !w.hasSize || w._full == null) return;
    final Rect r;
    try {
      r = MatrixUtils.transformRect(
        w.getTransformTo(this),
        Offset.zero & w.size,
      );
    } catch (_) {
      return; // Not in this screen's tree (another route).
    }
    final pageDx = r.center.dx - size.width / 2;
    final page = Rect.fromLTWH(pageDx, 0, size.width, size.height);
    if (!page.overlaps(screen)) return;
    _paintPage(canvas, w, r, page);
  }

  /// Share of the scrim that is at full strength; below it, it fades out.
  static const _scrimSolid = 0.8;

  /// Where the page's scroll view ends and its pinned buttons start.
  double _viewportBottom(_RenderWindow w) {
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(w);
    if (viewport is! RenderBox) return double.infinity;
    return MatrixUtils.transformPoint(
      viewport.getTransformTo(this),
      Offset(0, viewport.size.height),
    ).dy;
  }

  /// Bottom of the fixed header: where the page's own scroll view starts.
  double _headerBottom(_RenderWindow w) {
    final viewport = RenderAbstractViewport.maybeOf(w);
    if (viewport == null) return 0;
    return MatrixUtils.transformPoint(
      viewport.getTransformTo(this),
      Offset.zero,
    ).dy;
  }

  void _paintPage(Canvas canvas, _RenderWindow w, Rect r, Rect page) {
    final full = w._full!;
    final s = math.max(
      0.0,
      w.scroll?.hasPixels == true ? w.scroll!.pixels : 0.0,
    );
    // Where the slot's bottom is when the page is not scrolled.
    final needed = r.bottom + s + Bleed.tail;
    final sz = Bleed.band(
      pageWidth: page.width,
      needed: needed,
      imageW: w.phoneHeight == null ? full.width : w.phoneHeight! * 2,
      imageH: w.phoneHeight ?? full.height,
      dpr: dpr,
    );
    final h = sz.height;
    final bw = sz.width;
    final lift = reduce ? s : s * Bleed.parallax;
    final band = Rect.fromLTWH(
      page.left + (page.width - bw) / 2,
      needed - h - lift,
      bw,
      h,
    );
    final fade = reduce ? 1.0 : (1 - s / (h * 0.9)).clamp(0.0, 1.0);

    canvas.save();
    canvas.clipRect(page);

    // Soft copy behind everything.
    if (w._soft case final soft?) {
      paintImage(
        canvas: canvas,
        rect: page,
        image: soft,
        fit: BoxFit.cover,
        opacity: Bleed.glowAlpha,
        filterQuality: FilterQuality.medium,
      );
    }

    // Sharp band, its edges faded into the soft copy. The faded band is
    // baked into one image once per picture and size (no layer and no
    // masks to run each frame), so a slide or scroll just draws it.
    if (fade > 0) {
      final baked = w._bake(
        full,
        Size(bw, h),
        dpr,
        topFade: needed - h > 0,
        sideFade: bw < page.width,
      );
      // On whole screen pixels, one image pixel to one screen pixel, so
      // the baked band is copied, not resampled a second time.
      canvas.drawImageRect(
        baked,
        Offset.zero & Size(baked.width.toDouble(), baked.height.toDouble()),
        Rect.fromLTWH(
          (band.left * dpr).roundToDouble() / dpr,
          (band.top * dpr).roundToDouble() / dpr,
          (baked.width - bw * dpr).abs() < 1 ? baked.width / dpr : bw,
          (baked.height - h * dpr).abs() < 1 ? baked.height / dpr : h,
        ),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, fade)
          ..filterQuality = FilterQuality.medium,
      );
    }

    if (dark) {
      canvas.drawRect(page, Paint()..color = const Color(0x26000000));
    }

    // Behind the header and the verse heading: keeps their text readable.
    // The heading scrolls away with the page but the header stays, so the
    // scrim never gets shorter than the header needs (D105). Once the
    // heading has gone it turns see-through, with a soft pool of ground
    // behind the name and date, so the picture shows around them (D106).
    // At rest ([gone] is 0) it is unchanged.
    final header = _headerBottom(w);
    final floor = math.min(r.top + s + 6, header / _scrimSolid);
    final gone = ((floor - (r.top + 6)) / 48).clamp(0.0, 1.0);
    final reach = math.max(r.top + 6, floor) * (1 + 0.15 * gone);
    // A festival's card above the heading (D118) makes the scrim tall: then
    // it reaches a little into the picture and fades over its last 50 dp, so
    // the verse number and its buttons stay as clear as without the card.
    final scrimH = reach + (reach - 250).clamp(0.0, 28.0) * (1 - gone);
    if (scrimH > 0) {
      final scrim = Rect.fromLTWH(page.left, 0, page.width, scrimH);
      final alpha = ui.lerpDouble(
        Bleed.scrimAlpha(dark),
        Bleed.bandAlpha(dark),
        gone,
      )!;
      canvas.drawRect(
        scrim,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ground.withValues(alpha: alpha),
              ground.withValues(alpha: alpha),
              ground.withValues(alpha: 0),
            ],
            stops: [
              0,
              ui.lerpDouble(
                math.max(_scrimSolid, 1 - 50 / scrimH),
                0.45,
                gone,
              )!,
              1,
            ],
          ).createShader(scrim),
      );
    }
    if (gone > 0) {
      // In full before the band has thinned much, so nothing dips between.
      final pool = ground.withValues(
        alpha: Bleed.poolAlpha(dark) * math.min(1, gone * 3),
      );
      // A quarter oval from the top left corner, so it has no outline of
      // its own: it only melts away to the right and downwards.
      final corner = Offset(math.max(page.left, r.left - 20), 0);
      final oval = Size(360, header * 1.6);
      canvas.drawRect(
        Rect.fromLTRB(page.left, 0, corner.dx + oval.width, oval.height),
        Paint()
          ..shader = ui.Gradient.radial(
            corner,
            oval.width,
            [pool, pool, ground.withValues(alpha: 0)],
            const [0, 0.72, 1],
            TileMode.clamp,
            (Matrix4.identity()
                  ..scaleByDouble(1, oval.height / oval.width, 1, 1))
                .storage,
          ),
      );
    }

    // On an upright tablet the text has the full width (D109): the ground
    // rises softly over the picture's foot and covers the rest of the page.
    if (w.fullWidth) {
      const rise = 44.0;
      final top = r.bottom - rise;
      final solid = ground.withValues(alpha: Bleed.cardAlpha(dark));
      final under = Rect.fromLTRB(page.left, top, page.right, page.bottom);
      if (under.height > 0) {
        canvas.drawRect(
          under,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, top),
              Offset(0, r.bottom + 8),
              [ground.withValues(alpha: 0), solid],
            ),
        );
      }
      canvas.restore();
      return;
    }

    // Reading card: moves with the text, and always covers the pinned
    // buttons, also where a festival's card pushes the picture down onto
    // them on a short phone (D118).
    final cardTop = math.min(r.bottom + 4, _viewportBottom(w));
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(r.left - 8, cardTop, r.right + 8, page.bottom + 40),
        topLeft: const Radius.circular(22),
        topRight: const Radius.circular(22),
      ),
      Paint()..color = ground.withValues(alpha: Bleed.cardAlpha(dark)),
    );
    canvas.restore();
  }
}
