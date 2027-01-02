import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../state/app_state.dart';
import 'first_use_hints.dart';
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
    this.playOn,
  });

  final List<Verse> group;
  final bool big;

  /// Turns this screen's page for Previous and Next on the phone's player.
  final ListenTurn? turn;

  /// How Listen plays on from this screen when "Listen continuously" is on
  /// (D93); null where it plays one verse only (the Daily verse).
  final PlayOn? playOn;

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
    // "Listen to this chapter" opened this page: start at once (D93).
    final state = AppScope.state(context);
    if (listen != null && state.chapterListenAt == group.first.id) {
      state.chapterListenAt = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _tap(context, listen, wholeChapter: true);
      });
    }
    if (active && big && listen.playingOn) {
      return _PlayingOn(listen: listen, onTap: () => _tap(context, listen));
    }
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
    if (!loading) {
      // The tip for "Listen continuously" points here (D93).
      return big && playOn != null
          ? HintTarget(kind: HintKind.playsOn, child: button)
          : button;
    }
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

  void _tap(
    BuildContext context,
    ListenController? listen, {
    bool wholeChapter = false,
  }) {
    if (listen == null) return;
    final state = AppScope.state(context);
    final on = playOn;
    final PlayOn? plays = on == null
        ? null
        : wholeChapter && on.ownList
        // "Listen to day 4" (D121) plays the day, whatever the switch says.
        ? const PlayOn(chapterStops: false, ownList: true)
        : wholeChapter
        ? PlayOn(
            chapterStops: on.chapterStops,
            listEnd: on.listEnd,
            wholeChapter: true,
          )
        : state.listenContinuously
        ? PlayOn(
            chapterStops: on.chapterStops,
            listEnd: on.listEnd,
            timer: on.timer,
            ownList: on.ownList,
            // Switched off in Settings meanwhile: ends after this verse.
            stillOn: () => state.listenContinuously,
          )
        : null;
    if (state.activeHint == HintKind.playsOn) {
      state.dismissHint(HintKind.playsOn);
    }
    final lang = AppScope.language(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    listen.toggle(
      group,
      lang: lang,
      settings: state,
      turn: turn,
      playOn: plays,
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
        state.countListened();
      },
    );
  }
}

/// Listen while it plays on (D93, his pick 23 Dec): a pause icon with the
/// time left, the session's progress along the bottom edge, and a separate
/// moon that opens "When should Listen stop?".
class _PlayingOn extends StatelessWidget {
  const _PlayingOn({required this.listen, required this.onTap});
  final ListenController listen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paused = listen.paused;
    final solid = !paused;
    final fg = solid ? Theme.of(context).colorScheme.surface : Palette.teal;
    final radius = BorderRadius.circular(16);
    final minutes = listen.minutesLeft;
    final style = TextStyle(
      fontFamily: bodyFontOf(context),
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: fg,
    );
    return Container(
      key: const ValueKey('listen-button'),
      height: 56,
      decoration: BoxDecoration(
        color: solid ? Palette.teal : null,
        borderRadius: radius,
        border: Border.all(color: Palette.teal, width: solid ? 2 : 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: paused ? l10n.listenResume : l10n.listenPause,
                      child: InkWell(
                        key: const ValueKey('listen-pause'),
                        onTap: onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    paused
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                    size: 24,
                                    color: fg,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    minutes == null
                                        ? (paused
                                              ? l10n.listenResume
                                              : l10n.listenPause)
                                        : l10n.minutesLeft(
                                            context.digits('$minutes'),
                                          ),
                                    maxLines: 1,
                                    style: style,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 1.5,
                    height: 32,
                    color: fg.withValues(alpha: 0.45),
                  ),
                  Semantics(
                    button: true,
                    label: l10n.sleepTimerTitle,
                    child: InkWell(
                      key: const ValueKey('sleep-timer'),
                      onTap: () => showSleepTimer(context, listen),
                      child: SizedBox(
                        width: 48,
                        height: 56,
                        child: Icon(
                          Icons.bedtime_outlined,
                          size: 24,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: LinearProgressIndicator(
                    key: const ValueKey('session-progress'),
                    value: listen.sessionProgress,
                    minHeight: 4,
                    color: fg,
                    backgroundColor: fg.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "When should Listen stop?" (D93): end of the chapter, or a sleep timer.
/// On the daily verse only timers, from 5 minutes (D101).
/// Big rows; one tap picks and closes. Scrolls on a small phone with big
/// text.
Future<void> showSleepTimer(BuildContext context, ListenController listen) {
  final l10n = context.l10n;
  final font = bodyFontOf(context);
  final current = listen.timerLeft == null ? null : listen.timerChoice;
  final daily = listen.timerOnly;
  final choices = <(int?, String)>[
    if (!daily) (null, l10n.stopAtChapterEnd),
    for (final m
        in daily
            ? ListenController.dailyTimerChoices
            : ListenController.timerChoices)
      (m, m == 60 ? l10n.stopInHour : l10n.stopInMinutes(context.digits('$m'))),
  ];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.sleepTimerTitle,
                style: TextStyle(
                  fontFamily: font,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              for (final (minutes, label) in choices)
                Semantics(
                  selected: minutes == current,
                  child: InkWell(
                    key: ValueKey('stop-${minutes ?? 'chapter'}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      listen.setTimer(
                        minutes == null ? null : Duration(minutes: minutes),
                      );
                      Navigator.pop(sheet);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Row(
                        children: [
                          Icon(
                            minutes == current
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: Palette.teal,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(fontFamily: font, fontSize: 19),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                l10n.stopSheetNote,
                style: TextStyle(
                  fontFamily: font,
                  fontSize: 16,
                  color: Palette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
