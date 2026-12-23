#!/usr/bin/env python3
"""Fails if a built app bundle (.aab) lacks an icon that Listen's player in
the notification shade and on the lock screen needs (D90). Without an
icon, Android 13 and later refuse the whole player, silently. (APKs shorten file names, so only
bundles can be checked this way; tools/player_test.sh checks the APK.)

Usage: python3 tools/check_player_icons.py app-release.aab
"""
import re
import sys
import zipfile

NEEDED = (
    'audio_service_pause',
    'audio_service_play_arrow',
    'audio_service_skip_next',
    'audio_service_skip_previous',
    'ic_stat_listen',
    'ic_stat_reminder',
)
names = zipfile.ZipFile(sys.argv[1]).namelist()
have = {
    m.group(1)
    for n in names
    if (m := re.search(r'res/drawable[^/]*/([a-z0-9_]+)\.(?:png|xml|webp)$', n))
}
missing = [n for n in NEEDED if n not in have]
if missing:
    print('::error::Icons missing from the build, so the phone would show no '
          f'Listen player: {", ".join(missing)}. See '
          'android/app/src/main/res/raw/keep.xml (D90).')
    sys.exit(1)
print('Player icons present:', ', '.join(NEEDED))
