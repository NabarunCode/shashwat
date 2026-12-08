import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/picture_card.dart';
import '../widgets/sanskrit_text.dart';
import 'full_home.dart';
import 'settings_screen.dart';
import 'verse_screen.dart';

/// Simple mode (design/Simple.dc.html): today's verse, its picture, the
/// meaning in one language, a big Listen, Previous and Next. Nothing else.
class SimpleHome extends StatefulWidget {
  const SimpleHome({super.key});

  @override
  State<SimpleHome> createState() => _SimpleHomeState();
}

class _SimpleHomeState extends State<SimpleHome> {
  /// Null means today's verse; set when the person taps Previous or Next.
  String? _verseId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final today = library.today(state.now, state.firstLaunch);
    final verse = (_verseId == null ? null : library.byId(_verseId!)) ?? today;
    final group = library.groupOf(verse);
    final prev = library.previousGroup(verse, wisdomOnly: state.wisdomOnly);
    final next = library.nextGroup(verse, wisdomOnly: state.wisdomOnly);
    final size = state.simpleTextSize;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Short form so the date always fits on one line ("Tue, 8 Dec").
    final date = DateFormat('EEE, d MMM', locale).format(state.now);
    final isToday = group.any((v) => v.id == today.id);
    final id = context.verseLabel(group);
    final scripts = group.map((v) => v.sanskritFor(lang)).whereType<String>();
    final sanskrit = scripts.isEmpty ? null : scripts.join('\n');
    final meaning = textForGroup(group, TranslationMode.plain, lang);
    final fallbackNote = meaning.isEmpty
        ? null
        : switch (meaning.fallbackFrom) {
            null => null,
            'en' => l10n.fallbackEnglish,
            _ => l10n.fallbackMode,
          };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              // The text fades out above the buttons, so it reads as "scroll
              // for more" rather than cut off.
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
                  stops: [0.9, 1],
                ).createShader(rect),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.appName,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  color: Palette.saffron,
                                ),
                              ),
                              Text(
                                date,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Palette.mutedSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const LanguageButton(big: true),
                        const SizedBox(width: 8),
                        _SquareButton(
                          label: lang == ContentLanguage.en
                              ? 'A+'
                              : lang == ContentLanguage.hi
                              ? 'अ+'
                              : 'অ+',
                          tooltip: l10n.textBigger,
                          onTap: state.cycleSimpleTextSize,
                        ),
                        const SizedBox(width: 8),
                        _SquareButton(
                          icon: Icons.settings_outlined,
                          tooltip: l10n.settings,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _VerseHeading(
                      label: isToday ? l10n.todayLabel : l10n.verseLabel,
                      number: id,
                      size: size,
                      backToToday: isToday
                          ? null
                          : () => setState(() => _verseId = null),
                    ),
                    const SizedBox(height: 14),
                    PictureCard(
                      motif: verse.pictureMotif,
                      seed: verse.id,
                      semanticLabel: l10n.pictureLabel(id),
                      // A short banner, so the meaning shows without scrolling.
                      height: 110,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    const SizedBox(height: 14),
                    if (fallbackNote != null) ...[
                      Text(
                        fallbackNote,
                        style: TextStyle(fontSize: 15, color: Palette.muted),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      meaning.text ?? l10n.noTranslationYet,
                      style: TextStyle(
                        fontSize: size + 2,
                        height: 1.5,
                        color: meaning.isEmpty
                            ? Palette.muted
                            : Palette.textBright,
                      ),
                    ),
                    TranslationCredit(text: meaning, fontSize: 15),
                    if (sanskrit != null) ...[
                      const SizedBox(height: 16),
                      SanskritBlock(
                        sanskrit,
                        style: TextStyle(
                          fontSize: size,
                          height: 1.5,
                          color: Palette.sanskrit,
                          fontFamily: lang == ContentLanguage.bn
                              ? bodyFontFor(lang)
                              : titleFont,
                        ),
                      ),
                    ],
                    if (verse.hasPassage) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Palette.saffron,
                          minimumSize: const Size.fromHeight(44),
                          textStyle: TextStyle(
                            fontFamily: bodyFontOf(context),
                            fontSize: 17,
                          ),
                        ),
                        onPressed: () =>
                            TodayVerseCard.openPassage(context, verse),
                        child: Text(
                          l10n.readFullPassage(
                            context.digits(verse.passageStart!),
                            context.digits(verse.passageEnd!),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: Palette.line),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(68),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      textStyle: TextStyle(
                        fontFamily: bodyFontOf(context),
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      for (final v in group) {
                        state.markRead(v.id);
                      }
                      showAudioSoon(context);
                    },
                    icon: const Icon(Icons.play_arrow, size: 30),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.listenSoon, maxLines: 1),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BigButton(
                          label: l10n.previousVerse,
                          border: Palette.line,
                          onTap: prev == null
                              ? null
                              : () => setState(() => _verseId = prev.first.id),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _BigButton(
                          label: l10n.nextVerse,
                          border: Palette.teal,
                          onTap: next == null
                              ? null
                              : () {
                                  for (final v in group) {
                                    state.markRead(v.id);
                                  }
                                  setState(() => _verseId = next.first.id);
                                },
                        ),
                      ),
                    ],
                  ),
                  // Full view is one tap away, never hidden in Settings.
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.muted,
                      minimumSize: const Size.fromHeight(44),
                      textStyle: TextStyle(
                        fontFamily: bodyFontOf(context),
                        fontSize: 16,
                      ),
                    ),
                    onPressed: () => state.mode = AppMode.full,
                    icon: const Icon(Icons.auto_stories_outlined, size: 20),
                    label: Text(l10n.switchToFull),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The verse heading always takes the same two lines, a small label and the
/// verse number, so moving between a single verse and a long group like
/// 1.26 to 1.30 never pushes the screen down. A long number shrinks to fit.
class _VerseHeading extends StatelessWidget {
  const _VerseHeading({
    required this.label,
    required this.number,
    required this.size,
    this.backToToday,
  });
  final String label;
  final String number;
  final double size;
  final VoidCallback? backToToday;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Palette.saffron,
                  ),
                ),
              ),
              if (backToToday != null)
                Flexible(
                  flex: 2,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.teal,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 36),
                      textStyle: TextStyle(
                        fontFamily: bodyFontOf(context),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: backToToday,
                    icon: const Icon(Icons.today_outlined, size: 18),
                    label: Text(
                      context.l10n.backToToday,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: (size + 6) * 1.35,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                number,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: size + 6,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: Palette.textBright,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    this.label,
    this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final String? label;
  final IconData? icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Palette.line, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: icon != null
                ? Icon(icon, size: 26, color: Palette.text)
                : Text(
                    label!,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.border,
    required this.onTap,
  });
  final String label;
  final Color border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(58),
      backgroundColor: Palette.surface,
      foregroundColor: Palette.text,
      side: BorderSide(color: border, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(
        fontFamily: bodyFontOf(context),
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
    ),
    onPressed: onTap,
    child: Text(label, textAlign: TextAlign.center),
  );
}
