import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/choice_row.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/screen_shape.dart';

/// Settings > Advanced (D80): the rarely changed settings, out of the main
/// list. Network for chapter audio, Simple view opening on today's verse
/// (D76), the two Sanskrit switches, tips, and deleting downloaded audio.
class AdvancedScreen extends StatefulWidget {
  const AdvancedScreen({super.key});

  @override
  State<AdvancedScreen> createState() => _AdvancedScreenState();
}

class _AdvancedScreenState extends State<AdvancedScreen> {
  ListenController? _listen;
  int _used = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final listen = ListenScope.read(context);
    if (listen != _listen) {
      _listen = listen;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final used = await _listen?.usedBytes() ?? 0;
    if (mounted) setState(() => _used = used);
  }

  String _size(int bytes) {
    final mb = bytes / (1024 * 1024);
    return context.digits(
      mb < 10 ? '${mb.toStringAsFixed(1)} MB' : '${mb.round()} MB',
    );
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final listen = _listen;
    final muted = TextStyle(color: Palette.muted);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.advancedTitle)),
      body: ListView(
        key: const ValueKey('advanced-list'),
        padding: EdgeInsets.fromLTRB(
          pageSide(context, phone: 20),
          8,
          pageSide(context, phone: 20),
          32,
        ),
        children: [
          Text(
            l10n.downloadOnLabel,
            style: TextStyle(fontSize: 15, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          ChoiceRow<bool>(
            key: const ValueKey('network-choice'),
            choices: [
              Choice(false, l10n.networkWifiOnly),
              Choice(true, l10n.networkMobile),
            ],
            selected: state.mobileData,
            onChanged: (v) => state.mobileData = v,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.networkHint,
            style: TextStyle(fontSize: 14, height: 1.4, color: Palette.muted),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            key: const ValueKey('today-each-day'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.todayEachDay),
            subtitle: Text(l10n.todayEachDayHint, style: muted),
            value: state.todayEachDay,
            onChanged: (v) => state.todayEachDay = v,
          ),
          // On a tablet the verse is always open (D109).
          if (!ScreenShape.of(context).tablet)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.alwaysFullSanskrit),
              subtitle: Text(l10n.alwaysFullSanskritHint, style: muted),
              value: state.fullSanskrit,
              onChanged: (v) => state.fullSanskrit = v,
            ),
          // Simple view never shows the roman line, so no switch there.
          if (state.mode != AppMode.simple)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showRoman),
              subtitle: Text(l10n.showRomanHint, style: muted),
              value: state.showRoman,
              onChanged: (v) => state.showRoman = v,
            ),
          // Tips (D41) as a switch (D48): on while any tip is still to come;
          // turning it on shows them all again.
          SwitchListTile(
            key: const ValueKey('show-tips'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.showTipsAgain),
            subtitle: Text(l10n.showTipsAgainHint, style: muted),
            value: state.tipsOn,
            onChanged: (v) => state.tipsOn = v,
          ),
          if (listen != null && _used > 0 && listen.downloadProgress == null)
            ListTile(
              key: const ValueKey('delete-audio'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 56,
              leading: Icon(Icons.delete_outline, color: Palette.muted),
              title: Text(l10n.deleteAudio),
              subtitle: Text(l10n.audioSpaceUsed(_size(_used)), style: muted),
              onTap: () => _delete(listen),
            ),
        ],
      ),
    );
  }
}
