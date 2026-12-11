// The robot (D52) on an Android emulator: taps every reachable button in
// Simple and Full view, in English, Hindi and Bengali, and screenshots each
// new screen. Run by .github/workflows/emulator-test.yml, or by hand:
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/robot_test.dart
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
    shoot: (tester, name) => binding.takeScreenshot(name),
  );
}
