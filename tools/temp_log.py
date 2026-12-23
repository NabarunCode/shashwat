import re
p = 'lib/audio/listen_controller.dart'
s = open(p).read()
m = re.search(r'  final _voice = AudioPlayer\(.*?\);\n', s)
s = s[:m.end()] + """  JustAudioBackend() {
    Timer.periodic(const Duration(milliseconds: 200), (_) {
      final b = _bed;
      // ignore: avoid_print
      print('T voice=${_voice.playing} ${_voice.processingState.name} '
          'at ${_voice.position.inMilliseconds} item ${_voice.currentIndex} '
          'tanpura=${b?.playing} at ${b?.position.inMilliseconds}');
    });
  }
""" + s[m.end():]
open(p, 'w').write(s)
