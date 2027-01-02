import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'follow_spoken.dart';
import 'l10n_ext.dart';
import 'living_picture.dart';
import 'picture_card.dart';
import 'sanskrit_text.dart';
import 'spoken_text.dart';
import 'swipe_effect.dart';
import 'verse_frame.dart';

/// Living Listen (D123, his OK on the film of 2 Jan 2027): while Listen plays
/// and nobody touches the screen, the verse's picture fills it and moves
/// gently in depth, with the words being read under it.
///
/// Wraps each verse screen (Simple, the verse screen, Full's Daily verse), so
/// all three behave the same. It opens [openAfter] a tap on Listen or Resume,
/// and [reopenAfter] the last touch. One touch brings the buttons back while
/// the voice goes on. Paused or ended, the normal screen stays.
///
/// The verse screen underneath keeps turning its pages and following the
/// words, but is not drawn while covered.
class LivingListen extends StatefulWidget {
  const LivingListen({super.key, this.enabled = true, required this.child});

  /// Off: this screen shows something else now (another tab).
  final bool enabled;
  final Widget child;

  static const openAfter = Duration(seconds: 3);
  static const reopenAfter = Duration(seconds: 5);
  static const fadeIn = Duration(milliseconds: 1200);
  static const fadeOut = Duration(milliseconds: 450);

  /// The screen stays on this long without a touch, then goes dark as the
  /// phone is set to. Never with a sleep timer the reader chose.
  static const awakeFor = Duration(minutes: 10);

  @override
  State<LivingListen> createState() => _LivingListenState();
}

class _LivingListenState extends State<LivingListen>
    with WidgetsBindingObserver {
  final _covered = ValueNotifier(false);
  ListenController? _listen;
  ModalRoute<Object?>? _home;
  bool _running = false;
  Timer? _wait;
  _LivingRoute? _open;
  LivingArt? _art;
  int _loading = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _home = ModalRoute.of(context);
    final listen = ListenScope.read(context);
    if (listen == _listen) return;
    _listen?.removeListener(_onListen);
    _listen = listen?..addListener(_onListen);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _listen?.removeListener(_onListen);
    _wait?.cancel();
    _art?.dispose();
    final open = _open;
    _open = null;
    if (open != null && open.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (open.isActive) open.navigator?.removeRoute(open);
      });
    }
    _covered.dispose();
    super.dispose();
  }

  /// Sounding, or turning to the next page while it plays on.
  static bool _isRunning(ListenController l) =>
      !l.paused && (l.status == ListenStatus.playing || l.playingOn);

  void _onListen() {
    final running = _isRunning(_listen!);
    if (running == _running) return;
    _running = running;
    if (running) {
      _arm(LivingListen.openAfter);
    } else {
      _wait?.cancel();
      _close();
    }
  }

  void _onPointer(PointerEvent e) {
    if (!_running || _open != null) return;
    if (e is PointerDownEvent || e is PointerMoveEvent || e is PointerUpEvent) {
      _arm(LivingListen.reopenAfter);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from another app: the normal screen first.
    if (state == AppLifecycleState.resumed && _running && _open == null) {
      _arm(LivingListen.openAfter);
    }
  }

  void _arm(Duration after) {
    _wait?.cancel();
    _wait = Timer(after, _tryOpen);
  }

  bool get _mayOpen {
    final state = AppScope.state(context);
    final life = WidgetsBinding.instance.lifecycleState;
    return widget.enabled &&
        state.livingListen &&
        state.activeHint == null &&
        (life == null || life == AppLifecycleState.resumed) &&
        // With a screen reader the buttons must stay.
        !(MediaQuery.maybeOf(context)?.accessibleNavigation ?? false) &&
        // A sheet or another screen is on top.
        (_home?.isCurrent ?? true);
  }

  Future<void> _tryOpen() async {
    if (!mounted || !_running || _open != null) return;
    if (!_mayOpen) return _arm(const Duration(seconds: 2));
    final page = _listen!.page;
    final asset = PictureCard.assetFor(page?.first.id);
    if (page == null || asset == null) return;
    if (_art?.asset != asset) {
      _art?.dispose();
      _art = null;
      final mine = ++_loading;
      final art = await LivingArt.load(asset);
      if (!mounted || mine != _loading) return art?.dispose();
      _art = art;
      if (art == null) return;
      // Touched, paused or turned while it loaded: start over.
      if ((_wait?.isActive ?? false) || _open != null) return;
      if (!_running || !_mayOpen) return;
      if (_listen!.page?.first.id != page.first.id) {
        return _arm(const Duration(milliseconds: 100));
      }
    }
    final art = _art!;
    _art = null;
    final route = _open = _LivingRoute(
      listen: _listen!,
      page: page,
      art: art,
      covered: _covered,
      reduce: reduceMotion(context),
      tip: AppScope.state(context).takeLivingTip(),
    );
    await Navigator.of(context).push(route);
    if (!mounted || _open != route) return;
    _open = null;
    if (_running) _arm(LivingListen.reopenAfter);
  }

  void _close() {
    final open = _open;
    if (open == null || !open.isActive) return;
    open.isCurrent ? open.navigator?.pop() : open.navigator?.removeRoute(open);
  }

  @override
  Widget build(BuildContext context) =>
      _Cover(covered: _covered, child: widget.child);
}

/// Skips drawing its child while [covered]; layout, scrolling and page turns
/// go on. Costs nothing otherwise.
class _Cover extends SingleChildRenderObjectWidget {
  const _Cover({required this.covered, required super.child});
  final ValueNotifier<bool> covered;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCover(covered);

  @override
  void updateRenderObject(BuildContext context, _RenderCover r) =>
      r.covered = covered;
}

class _RenderCover extends RenderProxyBox {
  _RenderCover(this._covered);

  ValueNotifier<bool> _covered;
  set covered(ValueNotifier<bool> v) {
    if (v == _covered) return;
    if (attached) _covered.removeListener(markNeedsPaint);
    _covered = v;
    if (attached) _covered.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _covered.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _covered.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_covered.value) super.paint(context, offset);
  }
}

/// A route, so the phone's Back closes it and a reminder tap clears it.
class _LivingRoute extends PopupRoute<void> {
  _LivingRoute({
    required this.listen,
    required this.page,
    required this.art,
    required this.covered,
    required this.reduce,
    required this.tip,
  });

  final ListenController listen;
  final List<Verse> page;
  final LivingArt art;
  final ValueNotifier<bool> covered;
  final bool reduce, tip;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => false;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration =>
      reduce ? Duration.zero : LivingListen.fadeIn;
  @override
  Duration get reverseTransitionDuration =>
      reduce ? Duration.zero : LivingListen.fadeOut;

  void _status(AnimationStatus s) {
    // Changing it asks for a redraw, so never while a frame is being laid
    // out or drawn.
    final cover = s == AnimationStatus.completed;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _set(cover));
    } else {
      _set(cover);
    }
  }

  bool _gone = false;
  void _set(bool cover) {
    if (!_gone) covered.value = cover;
  }

  @override
  void install() {
    super.install();
    animation!.addStatusListener(_status);
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
  ) => LivingView(listen: listen, page: page, art: art, tip: tip);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
    child: child,
  );
}

/// One verse page on the whole screen.
class _Scene {
  _Scene(this.page, this.art, this.since);
  final List<Verse> page;
  final LivingArt art;
  final double since;
}

/// The whole-screen picture with the words being read.
class LivingView extends StatefulWidget {
  const LivingView({
    super.key,
    required this.listen,
    required this.page,
    required this.art,
    this.tip = false,
  });

  final ListenController listen;
  final List<Verse> page;

  /// The first picture; the view disposes it.
  final LivingArt art;
  final bool tip;

  /// This phone can't draw the movement smoothly: pictures stand still until
  /// the app is opened again. Checked on the first seconds of each opening.
  static bool still = false;

  /// A frame slower than this is not smooth, and this many are looked at.
  static const slowFrame = Duration(milliseconds: 28);
  static const framesLooked = 40;

  @override
  State<LivingView> createState() => _LivingViewState();
}

class _LivingViewState extends State<LivingView> with TickerProviderStateMixin {
  final _seconds = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tick);
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 1,
  );
  late _Scene _now = _Scene(widget.page, widget.art, 0);
  _Scene? _old;
  bool _back = false;

  /// The next page's picture, ready before the page turns.
  LivingArt? _ahead;
  String? _aheadFor;
  int _loading = 0;

  /// The pill: "Verse 2.48" for a while after a change, or the tip.
  String? _pill;
  bool _pillOn = false;
  Timer? _pillTimer, _awake;
  String? _verseId;
  bool _reduce = false;
  final _slow = <bool>[];

  @override
  void initState() {
    super.initState();
    _verseId = widget.listen.currentVerseId;
    widget.listen.addListener(_onListen);
    _slide.addStatusListener((s) {
      if (s == AnimationStatus.completed) _dropOld();
    });
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    unawaited(_lookAhead());
    _keepAwake();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotion(context);
    _moves ? (_ticker.isActive ? null : _ticker.start()) : _ticker.stop();
    if (widget.tip && _pill == null) {
      _pill = context.l10n.livingTip;
      _pillTimer = Timer(const Duration(milliseconds: 1600), () {
        _showPill(_pill!);
      });
    }
  }

  bool get _moves => !_reduce && !LivingView.still;

  @override
  void dispose() {
    widget.listen.removeListener(_onListen);
    _stopLooking();
    _pillTimer?.cancel();
    _awake?.cancel();
    unawaited(widget.listen.device.keepScreenOn(false));
    _ticker.dispose();
    _slide.dispose();
    _old?.art.dispose();
    _now.art.dispose();
    _ahead?.dispose();
    _seconds.dispose();
    super.dispose();
  }

  /// A phone that redraws 120 times a second draws this 60 times: the
  /// movement is slow, and it saves battery.
  void _tick(Duration t) {
    final s = t.inMicroseconds / 1e6;
    if (s - _seconds.value >= 0.014) _seconds.value = s;
  }

  void _onTimings(List<FrameTiming> frames) {
    // Not the fade in, and not a verse sliding in.
    if (_seconds.value < 1.6 || _slide.isAnimating || !_moves) return;
    for (final f in frames) {
      final work = f.buildDuration + f.rasterDuration;
      _slow.add(work > LivingView.slowFrame);
    }
    if (_slow.length < LivingView.framesLooked) return;
    if (_slow.where((s) => s).length * 2 > _slow.length) {
      LivingView.still = true;
      _ticker.stop();
    }
    _stopLooking();
  }

  bool _looking = true;
  void _stopLooking() {
    if (!_looking) return;
    _looking = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  /// The screen stays on while the picture shows, for a while; a reader who
  /// set a sleep timer wants it dark.
  void _keepAwake() {
    final listen = widget.listen;
    final asleep =
        listen.timerLeft != null &&
        (listen.timerChoice ?? 0) > ListenController.dailyTimer.inMinutes;
    if (asleep) return;
    unawaited(listen.device.keepScreenOn(true));
    _awake = Timer(
      LivingListen.awakeFor,
      () => unawaited(listen.device.keepScreenOn(false)),
    );
  }

  void _showPill(String text) {
    _pillTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _pill = text;
      _pillOn = true;
    });
    _pillTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _pillOn = false);
    });
  }

  Future<void> _lookAhead() async {
    final next = widget.listen.nextPage;
    final asset = PictureCard.assetFor(next?.first.id);
    if (next == null || asset == null || _aheadFor == next.first.id) return;
    _aheadFor = next.first.id;
    final art = await LivingArt.load(asset);
    if (!mounted || _aheadFor != next.first.id) return art?.dispose();
    _ahead?.dispose();
    _ahead = art;
  }

  void _onListen() {
    final page = widget.listen.page;
    final verse = widget.listen.currentVerseId;
    if (page == null) return;
    if (page.first.id != _now.page.first.id) {
      unawaited(_turn(page));
    } else if (verse != _verseId) {
      _verseId = verse;
      _named(verse);
    }
  }

  void _named(String? verse) {
    if (verse != null) {
      _showPill(context.l10n.verseTitle(context.digits(verse)));
    }
  }

  /// Listen went on to another page: it slides in over this one (D81).
  Future<void> _turn(List<Verse> page) async {
    final asset = PictureCard.assetFor(page.first.id);
    final mine = ++_loading;
    LivingArt? art;
    if (_ahead != null && _ahead!.asset == asset) {
      art = _ahead;
      _ahead = null;
    } else if (asset != null) {
      art = await LivingArt.load(asset);
    }
    if (!mounted || mine != _loading) return art?.dispose();
    if (art == null) return Navigator.of(context).pop();
    _dropOld();
    setState(() {
      _old = _now;
      _back = page.first.order < _now.page.first.order;
      _now = _Scene(page, art!, _seconds.value);
      _verseId = widget.listen.currentVerseId;
    });
    _named(_verseId);
    _reduce ? _slide.value = 1 : _slide.forward(from: 0);
    if (_reduce) _dropOld();
    _aheadFor = null;
    unawaited(_lookAhead());
  }

  void _dropOld() {
    final old = _old;
    if (old == null) return;
    _old = null;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => old.art.dispose());
  }

  bool _closing = false;
  void _leave() {
    if (_closing) return;
    _closing = true;
    final route = ModalRoute.of(context);
    if (route?.isCurrent ?? false) Navigator.of(context).pop();
  }

  Widget _scene(_Scene s, double width) {
    final moves = _slide.drive(CurveTween(curve: Curves.easeOutCubic));
    final side = _back ? -1.0 : 1.0;
    return AnimatedBuilder(
      key: ValueKey('living-${s.page.first.id}'),
      animation: moves,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          identical(s, _now)
              ? side * width * (1 - moves.value)
              : -side * width * 0.25 * moves.value,
          0,
        ),
        child: child,
      ),
      child: _ScenePage(
        listen: widget.listen,
        scene: s,
        seconds: _seconds,
        still: _reduce,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = _now.art.depth.lightTop;
    final old = _old;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: light ? Brightness.dark : Brightness.light,
        statusBarBrightness: light ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Palette.isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Semantics(
        button: true,
        label: context.l10n.livingTip,
        onTap: _leave,
        excludeSemantics: true,
        child: Listener(
          key: const ValueKey('living-listen'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _leave(),
          child: Material(
            color: Palette.ground,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                fit: StackFit.expand,
                children: [
                  if (old != null) _scene(old, box.maxWidth),
                  _scene(_now, box.maxWidth),
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 24,
                    left: 24,
                    right: 24,
                    child: AnimatedOpacity(
                      opacity: _pillOn ? 1 : 0,
                      duration: _reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 400),
                      child: Center(
                        child: Container(
                          key: const ValueKey('living-pill'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC071C1F),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Text(
                            _pill ?? '',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: bodyFontOf(context),
                              fontSize: 17,
                              height: 1.3,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page's picture and, under it, the verse being read.
class _ScenePage extends StatelessWidget {
  const _ScenePage({
    required this.listen,
    required this.scene,
    required this.seconds,
    required this.still,
  });

  final ListenController listen;
  final _Scene scene;
  final ValueNotifier<double> seconds;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final big = _bigText(context);
    return LayoutBuilder(
      builder: (context, box) {
        final end = livingLayout(box.biggest, big: big).end;
        final bottom = media.padding.bottom > 16 ? media.padding.bottom : 16.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                isComplex: true,
                willChange: true,
                painter: LivingPainter(
                  art: scene.art,
                  seconds: seconds,
                  since: scene.since,
                  groundColor: Palette.ground,
                  big: big,
                ),
              ),
            ),
            Positioned(
              top: end - 6,
              bottom: bottom,
              left: 0,
              right: 0,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: _Words(listen: listen, page: scene.page, still: still),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The Sanskrit while it is recited, then the meaning, each word lit as it is
/// read. Longer than its room, the text moves up with the voice.
class _Words extends StatefulWidget {
  const _Words({required this.listen, required this.page, required this.still});

  final ListenController listen;
  final List<Verse> page;
  final bool still;

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  late Verse _verse = widget.page.first;
  bool _sanskrit = true;

  @override
  void initState() {
    super.initState();
    widget.listen.addListener(_look);
    widget.listen.reading.addListener(_look);
    _read();
  }

  @override
  void dispose() {
    widget.listen.removeListener(_look);
    widget.listen.reading.removeListener(_look);
    super.dispose();
  }

  /// Keeps the last verse of its own page once Listen has moved on.
  bool _read() {
    final id = widget.listen.currentVerseId;
    final at = widget.page.indexWhere((v) => v.id == id);
    if (at < 0) return false;
    final part = widget.listen.reading.value;
    final sanskrit = part?.verseId == id ? part!.sanskrit : null;
    final verse = widget.page[at];
    final next =
        sanskrit ??
        // Not sounding yet: what will come first.
        (widget.listen.recitesSanskrit ? true : false);
    if (verse == _verse && next == _sanskrit) return false;
    _verse = verse;
    _sanskrit = next;
    return true;
  }

  void _look() {
    if (_read()) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.language(context);
    final sanskrit = _sanskrit ? _verse.sanskritFor(lang) : null;
    final plain = _verse.translations[lang.name]?['plain'] ?? '';
    return AnimatedSwitcher(
      duration: widget.still
          ? Duration.zero
          : const Duration(milliseconds: 400),
      child: sanskrit != null
          ? _Recited(
              key: ValueKey('living-sa-${_verse.id}'),
              listen: widget.listen,
              text: sanskrit,
              bengali: lang == ContentLanguage.bn,
              still: widget.still,
            )
          : _Panel(
              key: ValueKey('living-meaning-${_verse.id}'),
              builder: (controller, child) => FollowSpoken(
                controller: controller,
                rest: 0.3,
                time: const Duration(milliseconds: 700),
                child: child,
              ),
              child: SpokenText(
                pieces: [
                  SpokenPiece(plain, plains: plainsOf([_verse], lang)),
                ],
                lang: lang.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: bodyFontFor(lang),
                  fontSize: VerseFrame.meaningOf(context) + _extra(context),
                  height: 1.45,
                  color: Palette.textBright,
                ),
              ),
            ),
    );
  }
}

/// A little larger than on the verse screen: nothing else is on it. Not at
/// big text, where more lines help more.
double _extra(BuildContext context) => _bigText(context) ? 0 : 4;

/// App and phone text size together make the words big.
bool _bigText(BuildContext context) =>
    AppScope.state(context).textScale *
        MediaQuery.textScalerOf(context).scale(1) >=
    1.3;

/// Text in the middle of its room, or scrolled by its [controller] when it
/// is longer; the edges are soft.
class _Panel extends StatefulWidget {
  const _Panel({super.key, required this.builder, required this.child});

  final Widget Function(ScrollController controller, Widget child) builder;
  final Widget child;

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const _edge = 12.0;

  Widget _soft(Alignment from, Alignment to) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: from,
          end: to,
          colors: [Palette.ground, Palette.ground.withValues(alpha: 0)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      fit: StackFit.expand,
      children: [
        widget.builder(
          _controller,
          SingleChildScrollView(
            controller: _controller,
            physics: const NeverScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: _edge,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _edge,
          child: _soft(Alignment.topCenter, Alignment.bottomCenter),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: _edge,
          child: _soft(Alignment.bottomCenter, Alignment.topCenter),
        ),
      ],
    ),
  );
}

/// The Sanskrit, its half-verses lit in turn as they are recited. Both halves
/// take about the same time, so the share of the recording says which one.
class _Recited extends StatefulWidget {
  const _Recited({
    super.key,
    required this.listen,
    required this.text,
    required this.bengali,
    required this.still,
  });

  final ListenController listen;
  final String text;
  final bool bengali, still;

  @override
  State<_Recited> createState() => _RecitedState();
}

class _RecitedState extends State<_Recited> {
  /// The verse's two halves (a long metre has two lines in each).
  late final List<String> _halves = halves(widget.text);

  /// The half being recited; null when that is not known: all lit.
  int? _at;

  /// Each half's quarter-verses, one piece each at big text, so the page can
  /// follow them.
  late final List<List<String>> _padas = [
    for (final h in _halves) [for (final l in h.split('\n')) ...splitPadas(l)],
  ];
  late final _keys = [
    for (final h in _padas) [for (final _ in h) GlobalKey()],
  ];
  GlobalKey? _followed;

  static List<String> halves(String text) {
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.length <= 2) return lines;
    final all = lines.map(syllableCount).fold(0, (a, b) => a + b);
    var sum = 0;
    for (final (i, l) in lines.indexed) {
      sum += syllableCount(l);
      if (sum * 2 >= all && i + 1 < lines.length) {
        return [lines.take(i + 1).join('\n'), lines.skip(i + 1).join('\n')];
      }
    }
    return [text];
  }

  @override
  void initState() {
    super.initState();
    widget.listen.recited.addListener(_look);
    _at = _now() ?? _at;
  }

  @override
  void dispose() {
    widget.listen.recited.removeListener(_look);
    super.dispose();
  }

  int? _now() {
    final p = widget.listen.recited.value;
    if (p == null || _halves.length < 2) return null;
    final all = _halves.map(syllableCount).fold(0, (a, b) => a + b);
    if (all == 0) return null;
    return p * all < syllableCount(_halves.first) ? 0 : 1;
  }

  void _look() {
    final now = _now();
    if (now == null) return;
    _follow();
    if (now != _at) setState(() => _at = now);
  }

  /// Longer than its room at big text: the quarter being recited stays in
  /// view.
  void _follow() {
    if (!_big) return;
    final all = _padas.expand((h) => h).map(syllableCount).toList();
    final keys = _keys.expand((h) => h).toList();
    final said = widget.listen.recited.value! * all.fold(0, (a, b) => a + b);
    var sum = 0, at = 0;
    while (at < all.length - 1 && (sum += all[at]) <= said) {
      at++;
    }
    final context = keys[at].currentContext;
    if (_followed == keys[at] || context == null) return;
    _followed = keys[at];
    unawaited(
      Scrollable.ensureVisible(
        context,
        alignment: 0.35,
        duration: widget.still
            ? Duration.zero
            : const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
      ),
    );
  }

  bool _big = false;

  @override
  Widget build(BuildContext context) {
    _big = _bigText(context);
    final style = TextStyle(
      fontFamily: widget.bengali ? bodyFontFor(ContentLanguage.bn) : titleFont,
      fontSize: VerseFrame.sanskritOf(context) + _extra(context),
      height: 1.45,
    );
    return _Panel(
      builder: (controller, child) => child,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, h) in _halves.indexed)
            TweenAnimationBuilder<double>(
              tween: Tween(end: _at == null || _at == i ? 1 : 0.5),
              duration: widget.still
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              builder: (context, a, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (k, line) in (_big ? _padas[i] : [h]).indexed)
                    SanskritText(
                      line,
                      key: _big ? _keys[i][k] : null,
                      textAlign: TextAlign.center,
                      style: style.copyWith(
                        color: Palette.textBright.withValues(alpha: a),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
