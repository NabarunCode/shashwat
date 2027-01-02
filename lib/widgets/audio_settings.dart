import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../audio/audio_store.dart';
import '../audio/listen_controller.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'choice_row.dart';
import 'language_picker.dart';
import 'l10n_ext.dart';

/// Settings, "Listening" (D31, D39): which Sanskrit reading plays or none, the
/// background sound once there is one, and "Download all audio" with its
/// size, the network it uses and the space used; while it runs, MB done,
/// Pause and Stop (D80). "Delete downloaded audio" is in Settings >
/// Advanced.
class AudioSettings extends StatefulWidget {
  const AudioSettings({super.key});

  @override
  State<AudioSettings> createState() => _AudioSettingsState();
}

class _AudioSettingsState extends State<AudioSettings> {
  ListenController? _listen;
  int _used = 0;
  int? _total;
  bool _hasBed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final listen = ListenScope.of(context);
    if (listen != _listen) {
      _listen = listen;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final listen = _listen;
    if (listen == null || !mounted) return;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final used = await listen.usedBytes();
    final manifest = await listen.store.manifest();
    final total = await listen.downloadSize(
      [for (final v in library.verses) v.id],
      lang,
      state.sanskritVoice,
    );
    if (!mounted) return;
    setState(() {
      _used = used;
      _total = total;
      _hasBed = manifest?.bed != null;
    });
  }

  String _size(int bytes) {
    final mb = bytes / (1024 * 1024);
    return context.digits(
      mb < 10 ? '${mb.toStringAsFixed(1)} MB' : '${mb.round()} MB',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final listen = _listen;
    final progress = listen?.downloadProgress;
    final label = TextStyle(fontSize: 15, color: Palette.muted);
    return Column(
      key: const ValueKey('audio-settings'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Each row is its own stop for a screen reader (D116).
        Semantics(
          container: true,
          child: Text(l10n.sanskritAudio, style: label),
        ),
        const SizedBox(height: 8),
        ChoiceRow<SanskritVoice>(
          choices: [
            Choice(SanskritVoice.spoken, l10n.sanskritSpoken),
            Choice(SanskritVoice.chant, l10n.sanskritChant),
            Choice(SanskritVoice.off, l10n.sanskritOff),
          ],
          selected: state.sanskritVoice,
          onChanged: (v) async {
            if (v == state.sanskritVoice) return;
            state.sanskritVoice = v;
            // "Download all" and its size follow the reading (D80, D104).
            final downloading = await listen?.sanskritChanged() ?? false;
            if (!mounted) return;
            unawaited(_refresh());
            if (downloading) await _downloadAll(listen!);
          },
        ),
        // Plays on, verse after verse (D93). On by default (D98).
        const SizedBox(height: 8),
        SwitchListTile(
          key: const ValueKey('listen-continuously'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.listenContinuously),
          subtitle: Text(
            l10n.listenContinuouslyHint,
            style: TextStyle(color: Palette.muted),
          ),
          value: state.listenContinuously,
          onChanged: (v) {
            state.listenContinuously = v;
            listen?.playsOnChanged();
          },
        ),
        // The picture on the whole screen while Listen plays (D120).
        const SizedBox(height: 8),
        SwitchListTile(
          key: const ValueKey('living-listen-switch'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.livingListen),
          subtitle: Text(
            l10n.livingListenHint,
            style: TextStyle(color: Palette.muted),
          ),
          value: state.livingListen,
          onChanged: (v) => state.livingListen = v,
        ),
        if (_hasBed) ...[
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.bedOn),
            subtitle: Text(
              l10n.bedOnHint,
              style: TextStyle(color: Palette.muted),
            ),
            value: state.bedOn,
            onChanged: (v) => state.bedOn = v,
          ),
          if (state.bedOn)
            MergeSemantics(
              child: Semantics(
                label: l10n.bedVolume,
                child: Slider(
                  value: state.bedVolume,
                  min: 0.1,
                  onChanged: (v) {
                    state.bedVolume = v;
                    listen?.setBedVolume(v);
                  },
                ),
              ),
            ),
        ],
        if (listen != null) ...[
          const SizedBox(height: 8),
          Semantics(
            container: true,
            child: _DownloadRow(
              progress: progress,
              pausedAt: listen.pausedAt,
              wait: listen.downloadWait,
              total: _total,
              used: _used,
              size: _size,
              onStart: () => _downloadAll(listen, tapped: true),
              onPause: () => listen.stopDownload(pause: true),
              onStop: () {
                listen.stopDownload();
                _refresh();
              },
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _downloadAll(
    ListenController listen, {
    bool tapped = false,
  }) async {
    final l10n = context.l10n;
    final digits = context.digits;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await listen.downloadAll(
      [for (final v in library.verses) v.id],
      lang,
      state.sanskritVoice,
      onMobileData: !tapped
          ? null
          : () {
              state.mobileData = true;
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.downloadOnMobile)));
            },
    );
    final missing = listen.downloadMissing;
    final text = !ok
        ? l10n.downloadNeedsInternet
        // Finished on its own (not paused or stopped): say how it went
        // (review M3).
        : listen.pausedAt != null || missing == null
        ? null
        : missing == 0
        ? l10n.downloadComplete
        : l10n.downloadSomeMissing(digits('$missing'));
    if (text != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
    await _refresh();
  }
}

/// "Download all audio" (D31, D80): what it gets and how big, the network
/// it may use and the space used; while it runs or is paused, the bar, MB
/// done, and Pause or Resume plus Stop.
class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    required this.progress,
    required this.pausedAt,
    required this.wait,
    required this.total,
    required this.used,
    required this.size,
    required this.onStart,
    required this.onPause,
    required this.onStop,
  });
  final double? progress;
  final double? pausedAt;
  final DownloadWait? wait;
  final int? total;
  final int used;
  final String Function(int bytes) size;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final muted = TextStyle(color: Palette.muted, height: 1.4);
    final at = progress ?? pausedAt;
    if (at == null) {
      final total = this.total;
      return ListTile(
        key: const ValueKey('download-all-audio'),
        contentPadding: EdgeInsets.zero,
        minTileHeight: 56,
        leading: Icon(Icons.download_outlined, color: Palette.teal),
        title: Text(l10n.downloadAll),
        subtitle: Text(
          [
            if (total != null)
              state.sanskritVoice == SanskritVoice.off
                  ? l10n.downloadAllSizeMeaning(
                      languageNames[lang]!,
                      size(total),
                    )
                  : l10n.downloadAllSize(languageNames[lang]!, size(total))
            else
              l10n.downloadAllHint,
            [
              if (total != null) l10n.downloadAnyNetwork,
              if (used > 0) l10n.audioSpaceUsed(size(used)),
            ].join(' '),
          ].where((l) => l.isNotEmpty).join('\n'),
          key: const ValueKey('download-all-info'),
          style: muted,
        ),
        onTap: onStart,
      );
    }
    final percent = context.digits('${(at * 100).floor()}');
    final paused = progress == null;
    final total = this.total;
    final button = TextButton.styleFrom(
      foregroundColor: Palette.teal,
      minimumSize: const Size(48, 48),
    );
    return Padding(
      key: const ValueKey('download-all-audio'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 16),
            child: Icon(Icons.download_outlined, color: Palette.teal),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paused
                      ? l10n.downloadPaused(percent)
                      : switch (wait) {
                          DownloadWait.internet => l10n.downloadWaiting(
                            percent,
                          ),
                          DownloadWait.wifi => l10n.downloadWaitingWifi(
                            percent,
                          ),
                          null => l10n.downloadingAudio(percent),
                        },
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                // The same line as the Listen button's (D96): solid for what is
                // done, pale for what is left.
                LinearProgressIndicator(
                  value: at,
                  color: Palette.teal,
                  backgroundColor: Palette.teal.withValues(alpha: 0.2),
                ),
                if (total != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.downloadedOf(size((total * at).round()), size(total)),
                    style: muted,
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      key: ValueKey(
                        paused ? 'download-resume' : 'download-pause',
                      ),
                      style: button,
                      onPressed: paused ? onStart : onPause,
                      icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                      label: Text(
                        paused ? l10n.downloadResume : l10n.downloadPause,
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey('download-stop'),
                      style: button,
                      onPressed: onStop,
                      icon: const Icon(Icons.stop),
                      label: Text(l10n.downloadStop),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
