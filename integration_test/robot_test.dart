// The robot (D52) on an Android emulator: taps every reachable button in
// Simple and Full view, in English, Hindi and Bengali, and screenshots each
// new screen. Run by .github/workflows/emulator-test.yml, or by hand:
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/robot_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shashwat/data/verse_library.dart';

import 'robot.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  VerseLibrary? cached;
  defineRobot(
    library: () async => cached ??= await VerseLibrary.load(),
    prepare: (tester) async {
      // Android draws Flutter into a surface that can't be read back; this
      // swaps it for an image so screenshots work.
      await binding.convertFlutterSurfaceToImage();
    },
    shoot: (tester, name) async {
      // On a phone the last drawn frame can lag behind the widget tree (a
      // page still sliding in, a picture still decoding): let real time pass
      // and draw again before taking the picture.
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));
      }
      try {
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 3),
        );
      } on FlutterError {
        // A screen that animates for ever; the robot notes it separately.
      }
      await binding.takeScreenshot(name);
    },
  );
}
