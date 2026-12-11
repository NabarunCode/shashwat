// The robot (D52) on the computer: the same walk as on the emulator
// (integration_test/robot.dart), on a normal phone size with the real data.
// Quick way to check the robot itself. Not part of the PR checks (tag
// "robot"); run with: flutter test --tags robot test/robot_test.dart
@Tags(['robot'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../integration_test/robot.dart';
import 'support/ui_harness.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    PackageInfo.setMockInitialValues(
      appName: 'Shashwat',
      packageName: 'in.shashwat.gita',
      version: '1.1.0',
      buildNumber: '23',
      buildSignature: '',
    );
  });
  defineRobot(
    library: () async => realLibrary,
    prepare: (tester) async {
      tester.view.physicalSize = Phone.normal.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    },
    shoot: (tester, name) async {},
  );
}
