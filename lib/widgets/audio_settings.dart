import 'package:material_ui/material_ui.dart';

import '../audio/audio_store.dart';
import '../audio/listen_controller.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'choice_row.dart';
import 'l10n_ext.dart';

/// Settings, "Listening" (D31, D39): which Sanskrit reading plays, the
/// background sound once there is one, "Download all audio" (Wi-Fi only)
/// and "Delete downloaded audio" with the space used.
class AudioSettings extends StatefulWidget {
  const AudioSettings({super.key});

  @override
  State<AudioSettings> createState() => _AudioSettingsState();
}

class _AudioSettingsState extends State<AudioSettings> {
  ListenController? _listen;
  int _used = 0;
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
    if (listen == null) return;
    final used = await listen.usedBytes();
    final manifest = await listen.store.manifest();
    if (!mounted) return;
    setState(() {
      _used = used;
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
        Text(l10n.sanskritAudio, style: label),
        const SizedBox(height: 8),
        ChoiceRow<SanskritVoice>(
          choices: [
            Choice(SanskritVoice.spoken, l10n.sanskritSpoken),
            Choice(SanskritVoice.chant, l10n.sanskritChant),
          ],
          selected: state.sanskritVoice,
          onChanged: (v) {
            listen?.stop();
            state.sanskritVoice = v;
          },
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
            Semantics(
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
        ],
        if (listen != null) ...[
          const SizedBox(height: 8),
          ListTile(
            key: const ValueKey('download-all-audio'),
            contentPadding: EdgeInsets.zero,
            minTileHeight: 56,
            leading: Icon(Icons.download_outlined, color: Palette.teal),
            title: Text(
              progress == null
                  ? l10n.downloadAll
                  : l10n.downloadingAudio(
                      context.digits('${(progress * 100).floor()}'),
                    ),
            ),
            subtitle: progress == null
                ? Text(
                    l10n.downloadAllHint,
                    style: TextStyle(color: Palette.muted),
                  )
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(value: progress),
                  ),
            onTap: progress != null ? null : () => _downloadAll(listen),
          ),
          if (_used > 0 && progress == null)
            ListTile(
              key: const ValueKey('delete-audio'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              leading: Icon(Icons.delete_outline, color: Palette.muted),
              title: Text(l10n.deleteAudio),
              subtitle: Text(
                l10n.audioSpaceUsed(_size(_used)),
                style: TextStyle(color: Palette.muted),
              ),
              onTap: () => _delete(listen),
            ),
        ],
      ],
    );
  }

  Future<void> _downloadAll(ListenController listen) async {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await listen.downloadAll(
      [for (final v in library.verses) v.id],
      lang,
      state.sanskritVoice,
    );
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.downloadNeedsWifi)));
    }
    await _refresh();
  }

  Future<void> _delete(ListenController listen) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await listen.deleteAll();
    await _refresh();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.audioDeleted)));
  }
}
