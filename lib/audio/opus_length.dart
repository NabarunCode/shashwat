import 'dart:io';
import 'dart:typed_data';

/// How long an Ogg Opus file plays, from its first and last page, without
/// decoding it: the last page holds the total number of samples, always at
/// 48 kHz. The player only knows the length of the file playing now, and the
/// phone's progress bar needs the whole verse (D92). Null when [file] can't
/// be read or isn't Ogg Opus.
Future<Duration?> opusLength(File file) async {
  RandomAccessFile? f;
  try {
    f = await file.open();
    final size = await f.length();
    final head = await f.read(256);
    final opus = _find(head, 'OpusHead', 0);
    if (opus < 0 || opus + 12 > head.length) return null;
    final preSkip = ByteData.sublistView(head)
        .getUint16(opus + 10, Endian.little);
    // A page is at most 65,307 bytes, so the last one starts in this part.
    await f.setPosition(size > _maxPage ? size - _maxPage : 0);
    final tail = await f.read(_maxPage);
    for (var at = tail.length - 27; at >= 0; at--) {
      if (_find(tail, 'OggS', at, only: true) < 0) continue;
      // -1 means no packet ends on that page.
      final samples = ByteData.sublistView(tail)
          .getInt64(at + 6, Endian.little);
      if (samples < 0) continue;
      final ms = (samples - preSkip) * 1000 ~/ 48000;
      return ms > 0 ? Duration(milliseconds: ms) : null;
    }
    return null;
  } on FileSystemException {
    return null;
  } finally {
    await f?.close();
  }
}

const _maxPage = 65307;

/// Where [word] starts in [bytes], from [start] on (or only there); -1 if
/// it doesn't.
int _find(Uint8List bytes, String word, int start, {bool only = false}) {
  final last = only ? start : bytes.length - word.length;
  for (var i = start; i <= last && i + word.length <= bytes.length; i++) {
    var j = 0;
    while (j < word.length && bytes[i + j] == word.codeUnitAt(j)) {
      j++;
    }
    if (j == word.length) return i;
  }
  return -1;
}
