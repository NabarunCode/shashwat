// PROBE (test only, not for main): Full view's Daily verse on a small phone
// with big text. Repeats "Show full verse", scroll down and up, "Show less",
// to see whether the emulator freezes there and on which build.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/state/app_state.dart';

const cycles = 60;

Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  final end = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('focus: show full verse on the Daily verse', (t) async {
    await binding.convertFlutterSurfaceToImage();
    SharedPreferences.setMockInitialValues({
      'first_launch': '2026-12-07',
      'mode': 'full',
      'language': 'en',
      'theme': 'light',
      'last_verse': '1.32',
      'simple_day': '2026-12-13',
      'reveal_all': true,
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 13, 9),
    );
    final library = await VerseLibrary.load();
    await t.pumpWidget(ShashwatApp(state: state, library: library));
    await settle(t, 4000);
    final sw = Stopwatch()..start();
    for (var i = 1; i <= cycles; i++) {
      final scroll = find.byType(Scrollable).first;
      // Bring the toggle into view, then open the full verse.
      var open = find.text('Show full verse');
      for (var k = 0; k < 6 && open.evaluate().isEmpty; k++) {
        await t.drag(scroll, const Offset(0, -200));
        await settle(t, 400);
      }
      if (open.evaluate().isEmpty) {
        debugPrint('FOCUS $i no "Show full verse" found');
      } else {
        await t.tap(open.first);
        await settle(t);
      }
      for (var k = 0; k < 3; k++) {
        await t.drag(scroll, const Offset(0, -250));
        await settle(t, 500);
      }
      for (var k = 0; k < 3; k++) {
        await t.drag(scroll, const Offset(0, 250));
        await settle(t, 500);
      }
      var less = find.text('Show less');
      for (var k = 0; k < 6 && less.evaluate().isEmpty; k++) {
        await t.drag(scroll, const Offset(0, -200));
        await settle(t, 400);
      }
      if (less.evaluate().isNotEmpty) {
        await t.tap(less.first);
        await settle(t);
      }
      await t.drag(scroll, const Offset(0, 2000));
      await settle(t, 600);
      debugPrint('FOCUS cycle $i done at ${sw.elapsed.inSeconds} s');
    }
    debugPrint('FOCUS all $cycles cycles done');
  }, timeout: const Timeout(Duration(minutes: 40)));
}
