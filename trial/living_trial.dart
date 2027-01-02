// TRIAL ONLY (2 Jan 2027): runs the real app, swipes through verses, then
// shows Living Listen, and compares how long each frame took.
// flutter build apk --profile -t trial/living_trial.dart
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/main.dart' as app;

import 'living_picture.dart';

const _words =
    "Do your work. The results are not in your hands. Don't work only for "
    "the reward, and don't stop working either.";

class Phase {
  Phase(this.name, this.timings, this.length, this.hz);
  final String name;
  final List<FrameTiming> timings;
  final Duration length;
  final double hz;

  double _at(double q, Duration Function(FrameTiming) f) {
    final l = [for (final t in timings) f(t).inMicroseconds / 1000]..sort();
    return l.isEmpty ? 0 : l[((l.length - 1) * q).round()];
  }

  double raster(double q) => _at(q, (t) => t.rasterDuration);
  double build(double q) => _at(q, (t) => t.buildDuration);
  double get fps => timings.length * 1e6 / length.inMicroseconds;
  int late(double ms) => timings
      .where(
        (t) =>
            t.rasterDuration.inMicroseconds > ms * 1000 ||
            t.buildDuration.inMicroseconds > ms * 1000,
      )
      .length;

  String get line =>
      '$name: ${timings.length} frames, ${fps.toStringAsFixed(1)} fps of '
      '${hz.toStringAsFixed(0)} Hz; raster ms p50 ${raster(.5).toStringAsFixed(2)} '
      'p90 ${raster(.9).toStringAsFixed(2)} p99 ${raster(.99).toStringAsFixed(2)}; '
      'build ms p50 ${build(.5).toStringAsFixed(2)} p90 ${build(.9).toStringAsFixed(2)} '
      'p99 ${build(.99).toStringAsFixed(2)}; over 16.7 ms: ${late(16.7)}';
}

Future<Phase> _measure(String name, Future<void> Function() run) async {
  final got = <FrameTiming>[];
  void on(List<FrameTiming> l) => got.addAll(l);
  SchedulerBinding.instance.addTimingsCallback(on);
  final sw = Stopwatch()..start();
  await run();
  final length = sw.elapsed;
  // Timings arrive up to a second late.
  await Future<void>.delayed(const Duration(milliseconds: 1200));
  SchedulerBinding.instance.removeTimingsCallback(on);
  final hz = WidgetsBinding
      .instance.platformDispatcher.views.first.display.refreshRate;
  final p = Phase(name, got, length, hz);
  debugPrint('LIVING ${p.line}');
  return p;
}

Size get _screen {
  final v = WidgetsBinding.instance.platformDispatcher.views.first;
  return v.physicalSize / v.devicePixelRatio;
}

/// One left swipe across the middle of the page, as a finger makes it.
Future<void> _swipe(int id) async {
  final s = _screen;
  final g = GestureBinding.instance;
  final y = s.height * .45;
  var x = s.width * .85;
  final clock = Stopwatch()..start();
  g.handlePointerEvent(PointerDownEvent(pointer: id, position: Offset(x, y)));
  for (var i = 0; i < 9; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 16));
    final dx = -s.width * .07;
    x += dx;
    g.handlePointerEvent(
      PointerMoveEvent(
        pointer: id,
        timeStamp: clock.elapsed,
        position: Offset(x, y),
        delta: Offset(dx, 0),
      ),
    );
  }
  g.handlePointerEvent(
    PointerUpEvent(pointer: id, timeStamp: clock.elapsed, position: Offset(x, y)),
  );
  await Future<void>.delayed(const Duration(milliseconds: 650));
}

NavigatorState _navigator() {
  NavigatorState? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is StatefulElement && e.state is NavigatorState) {
      found = e.state as NavigatorState;
      return;
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  return found!;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('mode', 'simple');
  await prefs.setString('language', 'en');
  await prefs.setString('theme', 'dark');
  await prefs.setBool('swipe_hint_seen', true);
  await app.main();
  await Future<void>.delayed(const Duration(seconds: 6));
  final swipes = await _measure('verse swipes', () async {
    for (var i = 0; i < 14; i++) {
      await _swipe(900 + i);
    }
  });
  final art = await LivingArt.load();
  final nav = _navigator();
  unawaited(
    nav.push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => LivingScreen(art: art),
      ),
    ),
  );
  await Future<void>.delayed(const Duration(seconds: 1));
  debugPrint('LIVING SHOT');
  final living = await _measure(
    'living listen',
    () => Future<void>.delayed(const Duration(seconds: 20)),
  );
  debugPrint('LIVING DONE');
  unawaited(
    nav.pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => _Result(swipes: swipes, living: living),
      ),
    ),
  );
}

class LivingScreen extends StatefulWidget {
  const LivingScreen({super.key, required this.art, this.fixed});
  final LivingArt art;

  /// A still moment, for checking the picture.
  final double? fixed;

  @override
  State<LivingScreen> createState() => _LivingScreenState();
}

class _LivingScreenState extends State<LivingScreen>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController.unbounded(
    vsync: this,
    value: widget.fixed ?? 0,
  );
  final _word = ValueNotifier(0);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.fixed == null) {
      _t.animateTo(60, duration: const Duration(seconds: 60));
      _timer = Timer.periodic(
        const Duration(milliseconds: 320),
        (_) => _word.value = (_word.value + 1) % 21,
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final words = _words.split(' ');
    return Scaffold(
      backgroundColor: const Color(0xFF071C1F),
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: LivingPainter(widget.art, _t)),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: h * .735,
            child: RepaintBoundary(
              child: ValueListenableBuilder(
                valueListenable: _word,
                builder: (_, at, _) => Text.rich(
                  TextSpan(
                    children: [
                      for (final (i, w) in words.indexed) ...[
                        TextSpan(
                          text: w,
                          style: TextStyle(
                            color: Colors.white.withValues(
                              alpha: i > at ? .66 : 1,
                            ),
                            backgroundColor: i == at
                                ? const Color(0x70F5A83A)
                                : null,
                          ),
                        ),
                        const TextSpan(text: ' '),
                      ],
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, height: 1.45),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.swipes, required this.living});
  final Phase swipes, living;

  @override
  Widget build(BuildContext context) {
    final budget = 1000 / (living.hz <= 0 ? 60 : living.hz);
    final late = living.late(budget);
    final share = living.timings.isEmpty ? 1.0 : late / living.timings.length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              share <= .01 ? 'Smooth on this phone' : 'Not smooth enough here',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            for (final l in [
              'Living Listen: ${living.fps.toStringAsFixed(0)} pictures a second. '
                  'Late: $late of ${living.timings.length}.',
              living.line,
              swipes.line,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(l, style: const TextStyle(fontSize: 18)),
              ),
          ],
        ),
      ),
    );
  }
}
