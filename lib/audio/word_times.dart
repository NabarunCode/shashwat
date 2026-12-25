import 'dart:convert';

import 'package:flutter/services.dart';

/// When each word of the meaning audio is spoken (D82), so the word being
/// read can be marked on screen. Measured once from the audio files
/// (tools/audio/word_times/), bundled as assets/data/word_times.json:
///
///   {"en": {"2.47": [bytes, start0, start1, ..., end], ...}, "hi": ..., "bn": ...}
///
/// Times are in hundredths of a second from the start of the file, one
/// start per word of the Plain text split at spaces, then the end of the
/// last word. `bytes` is the size of the audio file the times were measured
/// on: a re-rendered file has another size, and then nothing is marked
/// rather than the wrong word.
class WordTimes {
  WordTimes(this._data);

  /// No timings (tests, or the asset missing).
  WordTimes.empty() : _data = const {};

  final Map<String, Map<String, List<int>>> _data;

  static const asset = 'assets/data/word_times.json';

  static WordTimes parse(String json) {
    final raw = jsonDecode(json) as Map<String, dynamic>;
    return WordTimes({
      for (final l in raw.entries)
        l.key: {
          for (final v in (l.value as Map<String, dynamic>).entries)
            v.key: (v.value as List).cast<int>(),
        },
    });
  }

  static Future<WordTimes> load([AssetBundle? bundle]) async {
    try {
      return parse(await (bundle ?? rootBundle).loadString(asset));
    } on Object {
      return WordTimes.empty();
    }
  }

  /// Word starts and the last word's end (hundredths), for the meaning file
  /// of [verseId] in [lang] when it is [bytes] long; null when unknown.
  List<int>? times(String lang, String verseId, int bytes) {
    for (final set in [lang, '$lang$nextTake']) {
      final t = _data[set]?[verseId];
      if (t != null && t.length >= 3 && t.first == bytes) return t.sublist(1);
    }
    return null;
  }

  /// Ending of the key for a language's re-recorded takes (`bn+`). While
  /// phones move from the old take to the new one, both have timings, so
  /// words light up with whichever is on the phone (D107).
  static const nextTake = '+';

  /// The word being spoken at [position] given [times]: the last word that
  /// has started, kept lit through the short pause after it, and null
  /// before the first word and once the last one has ended.
  static int? wordAt(List<int> times, Duration position) {
    final cs = position.inMilliseconds ~/ 10;
    final n = times.length - 1;
    if (n <= 0 || cs < times.first || cs >= times.last) return null;
    var lo = 0;
    var hi = n - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (times[mid] <= cs) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }
}

/// The word being read aloud now: word [index] of the Plain meaning of
/// [verseId] in [lang] (split at spaces).
class SpokenWord {
  const SpokenWord(this.verseId, this.lang, this.index);
  final String verseId;
  final String lang;
  final int index;

  @override
  bool operator ==(Object other) =>
      other is SpokenWord &&
      other.verseId == verseId &&
      other.lang == lang &&
      other.index == index;

  @override
  int get hashCode => Object.hash(verseId, lang, index);
}
