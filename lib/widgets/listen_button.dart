import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Listen for one page (a verse, or a linked group played verse by verse).
/// Same size and place as the old quiet button (D23: 48 dp, 52 in Simple);
/// now teal because it works (teal = tappable). Tap again to pause, and
/// once more to carry on (D68).
class ListenButton extends StatelessWidget {
  const ListenButton({
    super.key,
    required this.group,
    this.big = false,
    this.turn,
  });

  final List<Verse> group;
  final bool big;

  /// Turns this screen's page for Previous and Next on the phone's player.
  final ListenTurn? turn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final listen = ListenScope.of(context);
    final active = listen != null && listen.isActive(group);
    final loading = active && listen.status == ListenStatus.loading;
    final playing =
        active && listen.status == ListenStatus.playing && !listen.paused;
    // Paused from the notification or by a call: play icon and "Resume";
    // a tap carries on.
    final paused =
        active && listen.status == ListenStatus.playing && listen.paused;
    final iconSize = big ? 24.0 : 20.0;
    final radius = BorderRadius.circular(big ? 16 : 14);
    final button = OutlinedButton.icon(
      key: const ValueKey('listen-button'),
      style: OutlinedButton.styleFrom(
        minimumSize: Size.fromHeight(big ? 56 : 48),
        // Solid teal while playing (D47, his pick B on 11 Dec).
        foregroundColor: playing
            ? Theme.of(context).colorScheme.surface
            : Palette.teal,
        backgroundColor: playing ? Palette.teal : null,
        side: BorderSide(color: Palette.teal, width: playing ? 2 : 1.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: TextStyle(
          fontFamily: bodyFontOf(context),
          fontSize: big ? 18 : 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: () => _tap(context, listen),
      icon: Icon(
        playing
            ? Icons.pause_rounded
            : paused
            ? Icons.play_arrow_rounded
            : Icons.headphones_outlined,
        size: iconSize,
      ),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          loading
              ? l10n.listenLoadingPercent(
                  context.digits(
                    '${((listen.loadProgress ?? 0) * 100).floor()}',
                  ),
                )
              : playing
              ? l10n.listenPause
              : paused
              ? l10n.listenResume
              : l10n.listen,
          maxLines: 1,
        ),
      ),
    );
    if (!loading) return button;
    // While audio downloads, a line fills along the bottom edge (his pick,
    // 11 Dec 2026, option B): the text and icon stay clear of it.
    return Stack(
      children: [
        button,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: radius,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: LinearProgressIndicator(
                  key: const ValueKey('listen-progress-line'),
                  // Real progress once bytes arrive (empty until then).
                  value: listen.loadProgress ?? 0,
                  minHeight: 4,
                  color: Palette.teal,
                  backgroundColor: Palette.teal.withValues(alpha: 0.2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _tap(BuildContext context, ListenController? listen) {
    if (listen == null) return;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    listen.toggle(
      group,
      lang: lang,
      settings: state,
      turn: turn,
      onNote: (note) {
        final text = switch (note) {
          ListenNote.none => null,
          ListenNote.lowVolume => l10n.lowVolume,
          ListenNote.offline => l10n.audioOffline,
          // Once ever (D80).
          ListenNote.mobileData =>
            state.mobileNoteSeen ? null : l10n.mobileDataNote,
          ListenNote.failed => l10n.audioFailed,
          ListenNote.partial => l10n.audioPartial,
        };
        if (text == null) return;
        if (note == ListenNote.mobileData) state.markMobileNoteSeen();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      },
      // Listening to the end counts as reading (DESIGN.md 8).
      onListened: (heard) {
        for (final v in heard) {
          state.markRead(v.id);
        }
      },
    );
  }
}
