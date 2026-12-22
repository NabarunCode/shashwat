import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

// D91: one logo everywhere. The launcher icon, the Listen player and the
// daily reminder are all made from tools/icon/*.svg by render_icons.js.
void main() {
  test('every logo on the phone is made from the current logo files', () {
    final made = jsonDecode(
      File('tools/icon/rendered.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final f in ['background.svg', 'foreground.svg', 'icon.svg']) {
      final now = sha256.convert(File('tools/icon/$f').readAsBytesSync());
      expect(
        made[f],
        now.toString(),
        reason: '$f changed: run node tools/icon/render_icons.js',
      );
    }
    const res = 'android/app/src/main/res';
    for (final d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      final listen = File('$res/drawable-$d/ic_stat_listen.png');
      final reminder = File('$res/drawable-$d/ic_stat_reminder.png');
      expect(listen.readAsBytesSync(), reminder.readAsBytesSync());
    }
  });
}
