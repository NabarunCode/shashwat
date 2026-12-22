// A fresh install starts clean (Nabarun, 10 Dec 2026): Android must not
// restore settings, the reading place or audio from a Google backup.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android backup and device transfer are off', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final part in ['cloud-backup', 'device-transfer']) {
      final block = rules.split('<$part>')[1].split('</$part>')[0];
      for (final domain in ['root', 'file', 'database', 'sharedpref']) {
        expect(block, contains('domain="$domain" path="."'), reason: part);
      }
    }
  });

  // Background Listen (D47): Android 14+ crashes a foreground service that
  // has no type or lacks its permission, so Listen would die in the
  // background. Media-session notifications need no POST_NOTIFICATIONS.
  test('background Listen has its media playback service and permissions', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    for (final p in [
      'FOREGROUND_SERVICE',
      'FOREGROUND_SERVICE_MEDIA_PLAYBACK',
      'WAKE_LOCK',
    ]) {
      expect(manifest, contains('android.permission.$p"'), reason: p);
    }
    final service = manifest
        .split('com.ryanheise.audioservice.AudioService')[1]
        .split('</service>')[0];
    expect(service, contains('android:foregroundServiceType="mediaPlayback"'));
    expect(
      manifest,
      contains('com.ryanheise.audioservice.MediaButtonReceiver'),
    );
  });

  // Release builds shrink resources, and the notification icon is looked up
  // by name, so without a keep rule it can be stripped and the background
  // Listen notification fails (code 26 review).
  test('the Listen notification icon is kept in release builds', () {
    final media = File('lib/audio/media_session.dart').readAsStringSync();
    final icon = RegExp(r"androidNotificationIcon: 'drawable/(\w+)'")
        .firstMatch(media)!
        .group(1)!;
    // Made from the app's logo, one per screen density (D91).
    for (final d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(
        File('android/app/src/main/res/drawable-$d/$icon.png').existsSync(),
        isTrue,
        reason: d,
      );
    }
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    expect(keep, contains('@drawable/$icon'));
  });
}
