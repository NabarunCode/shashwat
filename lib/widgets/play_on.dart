// PROTOTYPE for pictures only (not committed to main).
import 'package:material_ui/material_ui.dart';
import '../state/scope.dart';
import '../data/models.dart';
import '../theme.dart';

abstract final class PlayOnProto {
  static bool on = false; // session line over the buttons
  static bool chapterButton = false;
  static bool settingsSwitch = false;
}

const _t = {
  ContentLanguage.en: [
    '18 min left · stops at chapter end',
    'Listen to this chapter',
    'About 21 min · 4.8 MB',
    'Listen continuously',
    'Plays on, verse after verse, to the end of the chapter. Off: one verse each time.',
  ],
  ContentLanguage.hi: [
    '18 मिनट बाकी · अध्याय के अंत में रुकेगा',
    'यह अध्याय सुनें',
    'लगभग 24 मिनट · 5.3 MB',
    'लगातार सुनें',
    'एक के बाद एक श्लोक, अध्याय के अंत तक। बंद: हर बार एक श्लोक।',
  ],
  ContentLanguage.bn: [
    '১৮ মিনিট বাকি · থামবে অধ্যায় শেষে',
    'পুরো অধ্যায় শুনুন',
    'প্রায় ২৪ মিনিট · ৫.৩ MB',
    'একটানা শুনুন',
    'একটার পর একটা শ্লোক, অধ্যায়ের শেষ পর্যন্ত। বন্ধ থাকলে প্রতিবার একটা শ্লোক।',
  ],
};

List<String> playOnText(BuildContext c) => _t[AppScope.language(c)]!;

/// One line over Previous, Listen, Next while Listen plays on: time left,
/// where it stops, and a thin bar for the whole session.
class SessionLine extends StatelessWidget {
  const SessionLine({super.key});
  @override
  Widget build(BuildContext context) {
    final s = playOnText(context);
    return InkWell(
      key: const ValueKey('session-line'),
      borderRadius: BorderRadius.circular(10),
      onTap: () {},
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Icon(Icons.playlist_play_rounded, size: 22, color: Palette.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(s[0],
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: TextStyle(
                          fontFamily: bodyFontOf(context),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Palette.teal))),
                ),
                Icon(Icons.expand_more_rounded, size: 22, color: Palette.teal),
              ]),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: 0.14,
                  minHeight: 4,
                  color: Palette.teal,
                  backgroundColor: Palette.teal.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChapterListenButton extends StatelessWidget {
  const ChapterListenButton({super.key});
  @override
  Widget build(BuildContext context) {
    final s = playOnText(context);
    final font = bodyFontOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.teal,
          minimumSize: const Size.fromHeight(56),
          side: BorderSide(color: Palette.teal, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        onPressed: () {},
        child: Row(children: [
          const Icon(Icons.headphones_outlined, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s[1], style: TextStyle(fontFamily: font, fontSize: 18, fontWeight: FontWeight.w600)),
                Text(s[2], style: TextStyle(fontFamily: font, fontSize: 15, color: Palette.muted)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class ContinuousSwitch extends StatelessWidget {
  const ContinuousSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final s = playOnText(context);
    return SwitchListTile(
      key: const ValueKey('continuous-switch'),
      contentPadding: EdgeInsets.zero,
      title: Text(s[3]),
      subtitle: Text(s[4], style: TextStyle(color: Palette.muted)),
      value: false,
      onChanged: (_) {},
    );
  }
}

const _btn = {
  ContentLanguage.en: '18 min',
  ContentLanguage.hi: '18 मिनट',
  ContentLanguage.bn: '১৮ মিনিট',
};

/// Listen while playing on: time left in the label, the session along the
/// bottom edge, and a separate moon part at the end for the sleep timer.
class PlayingOnButton extends StatelessWidget {
  const PlayingOnButton({super.key});
  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.surface;
    final radius = BorderRadius.circular(16);
    return SizedBox(
      height: 56,
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Palette.teal,
          child: Stack(children: [
            Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.pause_rounded, size: 24, color: fg),
                          const SizedBox(width: 6),
                          Text(_btn[AppScope.language(context)]!,
                              maxLines: 1,
                              style: TextStyle(
                                  fontFamily: bodyFontOf(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: fg)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              Container(width: 1.5, height: 32, color: fg.withValues(alpha: 0.45)),
              InkWell(
                key: const ValueKey('sleep-timer'),
                onTap: () => showTimerSheet(context),
                child: SizedBox(
                  width: 48,
                  height: 56,
                  child: Icon(Icons.bedtime_outlined, size: 24, color: fg),
                ),
              ),
            ]),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: 0.14,
                minHeight: 4,
                color: fg,
                backgroundColor: fg.withValues(alpha: 0.25),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

const _sheet = {
  ContentLanguage.en: ['When should Listen stop?', 'At the end of the chapter', 'In 15 minutes', 'In 30 minutes', 'In 1 hour', 'The verse playing always finishes, then the tanpura fades out.'],
  ContentLanguage.hi: ['सुनना कब रुके', 'अध्याय के अंत में', '15 मिनट में', '30 मिनट में', '1 घंटे में', 'चल रहा श्लोक पूरा होगा, फिर तानपूरा धीरे से थमेगा।'],
  ContentLanguage.bn: ['শোনা কখন থামবে', 'অধ্যায়ের শেষে', '১৫ মিনিট পরে', '৩০ মিনিট পরে', '১ ঘণ্টা পরে', 'চলতি শ্লোকটা শেষ হবে, তারপর তানপুরা আস্তে থামবে।'],
};

Future<void> showTimerSheet(BuildContext context) {
  final s = _sheet[AppScope.language(context)]!;
  final font = bodyFontOf(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s[0], style: TextStyle(fontFamily: font, fontSize: 22, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (var i = 1; i <= 4; i++)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.pop(c),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(children: [
                    Icon(i == 1 ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, color: Palette.teal),
                    const SizedBox(width: 16),
                    Expanded(child: Text(s[i], style: TextStyle(fontFamily: font, fontSize: 19))),
                  ]),
                ),
              ),
            const SizedBox(height: 6),
            Text(s[5], style: TextStyle(fontFamily: font, fontSize: 16, color: Palette.muted)),
          ],
        ),
      )),
    ),
  );
}
