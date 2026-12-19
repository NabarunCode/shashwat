// PROTOTYPE for pictures only (not committed).
import 'package:material_ui/material_ui.dart';
import '../state/scope.dart';
import '../data/models.dart';
import '../theme.dart';

abstract final class PlayOnProto {
  static bool on = false;
  static int mode = 0; // 0 verse, 1 chapter, 2 timer
}

const _t = {
  ContentLanguage.en: [
    'Stops after this verse',
    'Stops at the end of chapter 2',
    'Stops in 28 min',
    'When should Listen stop?',
    'After this verse',
    'At the end of the chapter',
    'In 15 minutes',
    'In 30 minutes',
    'In 1 hour',
    'The verse playing always finishes first.',
  ],
  ContentLanguage.hi: [
    'इस श्लोक के बाद रुकेगा',
    'अध्याय 2 के अंत में रुकेगा',
    '28 मिनट में रुकेगा',
    'सुनना कब रुके?',
    'इस श्लोक के बाद',
    'अध्याय के अंत में',
    '15 मिनट में',
    '30 मिनट में',
    '1 घंटे में',
    'चल रहा श्लोक हमेशा पूरा होगा।',
  ],
  ContentLanguage.bn: [
    'এই শ্লোকের পরে থামবে',
    'দ্বিতীয় অধ্যায়ের শেষে থামবে',
    '২৮ মিনিট পরে থামবে',
    'শোনা কখন থামবে?',
    'এই শ্লোকের পরে',
    'অধ্যায়ের শেষে',
    '১৫ মিনিট পরে',
    '৩০ মিনিট পরে',
    '১ ঘণ্টা পরে',
    'যে শ্লোক চলছে, সেটা সবসময় শেষ হবে।',
  ],
};

List<String> playOnText(BuildContext c) => _t[AppScope.language(c)]!;

class PlayOnSwap extends StatelessWidget {
  const PlayOnSwap({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      PlayOnProto.on ? const PlayOnRow() : child;
}

class PlayOnRow extends StatelessWidget {
  const PlayOnRow({super.key});
  @override
  Widget build(BuildContext context) {
    final s = playOnText(context);
    return TextButton(
      key: const ValueKey('play-on-row'),
      style: TextButton.styleFrom(
        foregroundColor: Palette.teal,
        minimumSize: const Size.fromHeight(48),
        textStyle: TextStyle(fontFamily: bodyFontOf(context), fontSize: 17),
      ),
      onPressed: () => showPlayOnSheet(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            PlayOnProto.mode == 1
                ? Icons.playlist_play_rounded
                : Icons.bedtime_outlined,
            size: 20,
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(s[PlayOnProto.mode], maxLines: 1, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.expand_more_rounded, size: 22),
        ],
      ),
    );
  }
}

Future<void> showPlayOnSheet(BuildContext context) {
  final s = playOnText(context);
  final font = bodyFontOf(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s[3],
                style: TextStyle(
                    fontFamily: font,
                    fontSize: 22,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (var i = 0; i < 5; i++)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.pop(c),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(children: [
                    Icon(
                      i == 3
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: Palette.teal,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(s[4 + i],
                          style: TextStyle(fontFamily: font, fontSize: 19)),
                    ),
                  ]),
                ),
              ),
            const SizedBox(height: 6),
            Text(s[9],
                style: TextStyle(
                    fontFamily: font, fontSize: 16, color: Palette.muted)),
          ],
        ),
      ),
    ),
  );
}
