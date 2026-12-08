// Runs the app on an Android emulator or phone and saves a screenshot of every
// step in integration_test/scenarios.dart. Run on GitHub Actions by
// .github/workflows/emulator-test.yml, or by hand with a device attached:
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/app_test.dart
//
// Screenshots land in build/emulator-screenshots/ (or $SCREENSHOT_DIR).
// This uses the real verse data (data/gita.json), not the test sample.
import 'package:integration_test/integration_test.dart';
import 'package:shashwat/data/verse_library.dart';

import 'scenarios.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  VerseLibrary? cached;

  defineScenarios(
    library: () async => cached ??= await VerseLibrary.load(),
    // Android draws Flutter into a surface that can't be read back; this
    // swaps it for an image for the rest of each test.
    prepare: (tester) => binding.convertFlutterSurfaceToImage(),
    shoot: (tester, name) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    },
  );
}
