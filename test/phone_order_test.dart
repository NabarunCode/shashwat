// Calls and headphones in every order, on the real player code (just_audio)
// with a simulated phone underneath: whatever the voice and the tanpura are
// doing, once the headphones are out both must be silent and stay silent
// until the reader taps (D92). Each try has its own random timings; a failing
// one prints its number, and the same number gives the same try again.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';

import 'listen_test.dart' show FakeFetcher, Settings;
import 'listen_test.dart' as l show serverFiles, verse;

/// One try's phone: its players and its random delays.
class Phone {
  Phone(int seed) : random = Random(seed);
  final Random random;
  final players = <PhonePlayer>{};
  final log = <String>[];

  /// Headphones are out: nothing may be told to play until the reader taps.
  bool quiet = false;
  String? broken;
  final _clock = Stopwatch()..start();

  void note(String what) => log.add('${_clock.elapsedMilliseconds} ms $what');

  /// Calls reach Android one after the other, each after a short while.
  Future<void> _last = Future.value();
  Future<void> call() => _last = _last.then(
    (_) => Future<void>.delayed(Duration(milliseconds: random.nextInt(5))),
  );

  /// Waits until no call has come for a while.
  Future<void> settled() async {
    Future<void>? seen;
    while (seen != _last) {
      await (seen = _last);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }

  Iterable<PhonePlayer> get sounding => players.where((p) => p.sounding);
}

class PhonePlayers extends JustAudioPlatform {
  final _byId = <String, PhonePlayer>{};

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final phone = Zone.current[#phone] as Phone;
    await phone.call();
    final player = _byId[request.id] = PhonePlayer(request.id, phone);
    phone.players.add(player);
    return player;
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    final player = _byId.remove(request.id);
    await player?.phone.call();
    player?.gone();
    return DisposePlayerResponse();
  }
}

/// Behaves like just_audio's Android side: plays while told to and loaded,
/// and reports the end.
class PhonePlayer extends AudioPlayerPlatform {
  PhonePlayer(super.id, this.phone);
  final Phone phone;
  final _events = StreamController<PlaybackEventMessage>.broadcast();
  bool wantsPlay = false;
  bool loop = false;
  var state = ProcessingStateMessage.idle;
  Timer? _end;

  bool get sounding => wantsPlay && state == ProcessingStateMessage.ready;

  static const verse = Duration(milliseconds: 45);

  void _tell() {
    _events.add(
      PlaybackEventMessage(
        processingState: state,
        updateTime: DateTime.now(),
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: verse,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
  }

  void _run() {
    _end?.cancel();
    if (!sounding || loop) return;
    _end = Timer(verse, () {
      state = ProcessingStateMessage.completed;
      _tell();
    });
  }

  void gone() {
    _end?.cancel();
    wantsPlay = false;
    phone.players.remove(this);
  }

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    await phone.call();
    state = ProcessingStateMessage.loading;
    _tell();
    await Future<void>.delayed(
      Duration(milliseconds: phone.random.nextInt(15)),
    );
    state = ProcessingStateMessage.ready;
    _tell();
    _run();
    return LoadResponse(duration: verse);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    if (phone.quiet) phone.broken ??= '${loop ? 'tanpura' : 'voice'} started';
    await phone.call();
    wantsPlay = true;
    phone.note('play ${loop ? 'tanpura' : 'voice'}');
    _run();
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    await phone.call();
    wantsPlay = false;
    phone.note('pause ${loop ? 'tanpura' : 'voice'}');
    _run();
    return PauseResponse();
  }

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async {
    await phone.call();
    loop = request.loopMode == LoopModeMessage.one;
    return SetLoopModeResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    await phone.call();
    return SetVolumeResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();
  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();
  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();
  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();
  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
    SetShuffleOrderRequest request,
  ) async => SetShuffleOrderResponse();
  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(
    SetAndroidAudioAttributesRequest request,
  ) async => SetAndroidAudioAttributesResponse();
  @override
  Future<SeekResponse> seek(SeekRequest request) async => SeekResponse();
  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async {
    gone();
    return DisposeResponse();
  }
}

/// The app's own player, with the phone's signals sent by the test.
class SignalledBackend extends JustAudioBackend {
  late void Function(PhoneSound sound) signal;

  @override
  set onPhoneSound(void Function(PhoneSound sound)? callback) =>
      signal = callback!;
}

const verses = ['2.20', '2.21', '2.22', '2.23', '2.24', '2.25'];

/// Plays [verses], sends [signals] in order at random moments, and returns
/// what went wrong, or null.
Future<String?> tryOnce(int seed, List<PhoneSound> signals, Directory dir) {
  final phone = Phone(seed);
  return runZoned(zoneValues: {#phone: phone}, () async {
    final backend = SignalledBackend();
    final listen = ListenController(
      store: AudioStore(
        root: dir,
        fetcher: FakeFetcher(
          l.serverFiles([
            for (final v in verses) ...[
              'sa-spoken/02/$v.opus',
              'en/02/$v.opus',
            ],
          ], bed: 'bed/tanpura.opus'),
        ),
      ),
      backend: backend,
      chapterVerseIds: (_) => verses,
    );
    unawaited(
      listen.toggle(
        [for (final v in verses) l.verse(v)],
        lang: ContentLanguage.en,
        settings: Settings(),
      ),
    );
    while (listen.status != ListenStatus.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    await Future<void>.delayed(
      Duration(milliseconds: phone.random.nextInt(200)),
    );
    for (final s in signals) {
      phone.note('signal ${s.name}');
      backend.signal(s);
      if (s == PhoneSound.gone) phone.quiet = true;
      // Often at once, as when a call ends and the headphones come out.
      await Future<void>.delayed(
        Duration(
          milliseconds: phone.random.nextInt(phone.random.nextInt(40) + 1),
        ),
      );
    }
    // Every order has been carried out by the phone, however far behind it
    // was; then nothing may sound any more.
    String? wrong;
    await phone.settled();
    for (var i = 0; i < 6 && wrong == null; i++) {
      if (phone.sounding.isNotEmpty) {
        wrong =
            '${phone.sounding.map((p) => p.loop ? 'tanpura' : 'voice')} '
            'still on';
      } else if (listen.status != ListenStatus.playing || !listen.paused) {
        wrong = 'not paused: ${listen.status} ${listen.paused}';
      }
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    wrong ??= phone.broken;
    phone.quiet = false;
    if (wrong == null) {
      // The reader taps Resume: both sounds come back.
      await listen.resume();
      phone.note('resume');
      final heard = <bool>{};
      for (var i = 0; i < 40 && heard.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        heard.addAll(phone.sounding.map((p) => p.loop));
      }
      if (heard.length < 2) wrong = 'after Resume only $heard sounded';
    }
    await listen.stop();
    await backend.dispose();
    return wrong == null
        ? null
        : 'try $seed ${signals.map((s) => s.name)}: $wrong\n'
              '  ${phone.log.join('\n  ')}';
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('phone_order');
    JustAudioPlatform.instance = PhonePlayers();
    for (final name in [
      'com.ryanheise.audio_session',
      'com.ryanheise.android_audio_manager',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  const gone = PhoneSound.gone;
  const borrowed = PhoneSound.borrowed;
  const returned = PhoneSound.returned;
  for (final (name, signals) in [
    ('headphones out', [gone]),
    ('a call, then headphones out', [borrowed, returned, gone]),
    ('headphones out during a call', [borrowed, gone, returned]),
    ('headphones out just before a call', [gone, borrowed, returned]),
    (
      'two calls, then headphones out',
      [borrowed, returned, borrowed, returned, gone],
    ),
    ('headphones out twice', [borrowed, returned, gone, gone]),
  ]) {
    test('$name: both sounds stop and stay off', () async {
      final tries = int.parse(Platform.environment['TRIES'] ?? '60');
      final wrong = <String>[];
      for (var from = 0; from < tries; from += 30) {
        final results = await Future.wait([
          for (var i = from; i < from + 30; i++)
            tryOnce(i, signals, Directory('${tmp.path}/$i')..createSync()),
        ]);
        wrong.addAll(results.nonNulls);
      }
      expect(
        wrong,
        isEmpty,
        reason: '${wrong.length} of $tries\n${wrong.take(2).join('\n')}',
      );
    });
  }
}
