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
