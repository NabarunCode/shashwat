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
import '../widgets/reading_controls.dart';
import '../widgets/sanskrit_text.dart';
import 'full_home.dart';
import 'read_screen.dart';
import 'settings_screen.dart';
import 'verse_screen.dart';

/// Simple mode (design/Simple.dc.html): today's verse, its picture, the
/// meaning in one language, a big Listen, Previous and Next. Nothing else.
///
/// It opens on the verse the person last read (AppState.lastVerseId), in
/// either view, with "Back to today's verse" one tap away. Swiping left or
/// right does the same as Next and Previous.
class SimpleHome extends StatelessWidget {
  const SimpleHome({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final today = library.today(state.now, state.firstLaunch);
    final last = state.lastVerseId;
    final verse = (last == null ? null : library.byId(last)) ?? today;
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
    void goPrev() {
      if (prev != null) state.lastVerseId = prev.first.id;
    }

    void goNext() {
      if (next == null) return;
      for (final v in group) {
        state.markRead(v.id);
      }
      state.lastVerseId = next.first.id;
    }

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
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v < -250) goNext();
                  if (v > 250) goPrev();
                },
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
                                // Never wraps: shrinks to fit beside the header buttons.
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    l10n.appName,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                      color: Palette.saffron,
                                    ),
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
                          const TextSizeButton(big: true),
                          const SizedBox(width: 8),
                          SettingsButton(
                            big: true,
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
                        label: [
                          isToday ? l10n.todayLabel : l10n.verseLabel,
                          if (state.wisdomOnly) l10n.pathWisdom,
                        ].join(' · '),
                        number: id,
                        size: size,
                        favouriteId: group.first.id,
                        backToToday: isToday
                            ? null
                            : () => state.lastVerseId = null,
                      ),
                      const SizedBox(height: 14),
                      PictureCard(
                        motif: verse.pictureMotif,
                        seed: verse.id,
                        semanticLabel: l10n.pictureLabel(id),
                        // A short banner, so the meaning shows without scrolling;
                        // shorter still on small phones.
                        height: MediaQuery.sizeOf(context).height < 720
                            ? 72
                            : 110,
                        borderRadius: BorderRadius.circular(20),
                        chapter: verse.chapter,
                      ),
                      const SizedBox(height: 14),
                      if (fallbackNote != null) ...[
                        Text(
                          fallbackNote,
                          style: TextStyle(
                            fontSize: 17,
                            color: Palette.mutedSoft,
                          ),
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
                      TranslationCredit(text: meaning, fontSize: 17),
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
                            foregroundColor: Palette.teal,
                            minimumSize: const Size.fromHeight(48),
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
            ),
            Divider(height: 1, thickness: 1, color: Palette.line),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BigButton(
                          label: l10n.previousVerse,
                          border: Palette.line,
                          onTap: prev == null ? null : goPrev,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _BigButton(
                          label: l10n.nextVerse,
                          border: Palette.saffron,
                          primary: true,
                          onTap: next == null ? null : goNext,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Quiet until audio works; it does not count as reading.
                  QuietListenButton(
                    big: true,
                    onPressed: () => showAudioSoon(context),
                  ),
                  // Chapters and Full view, one tap each (D23).
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          key: const ValueKey('simple-chapters'),
                          style: TextButton.styleFrom(
                            foregroundColor: Palette.teal,
                            minimumSize: const Size.fromHeight(48),
                            textStyle: TextStyle(
                              fontFamily: bodyFontOf(context),
                              fontSize: 17,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(
                                  title: Text(l10n.chaptersButton),
                                ),
                                body: const ReadTab(),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.list_alt, size: 22),
                          label: Text(l10n.chaptersButton),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Palette.muted,
                            minimumSize: const Size.fromHeight(48),
                            textStyle: TextStyle(
                              fontFamily: bodyFontOf(context),
                              fontSize: 17,
                            ),
                          ),
                          onPressed: () => state.mode = AppMode.full,
                          icon: const Icon(
                            Icons.auto_stories_outlined,
                            size: 20,
                          ),
                          label: Text(l10n.switchToFull),
                        ),
                      ),
                    ],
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
    required this.favouriteId,
    this.backToToday,
  });
  final String label;
  final String number;
  final double size;
  final String favouriteId;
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
                flex: 3,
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
                      minimumSize: const Size(0, 48),
                      textStyle: TextStyle(
                        fontFamily: bodyFontOf(context),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: backToToday,
                    icon: const Icon(Icons.today_outlined, size: 18),
                    label: Text(
                      context.l10n.navToday,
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
          child: Row(
            children: [
              Expanded(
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
              FavouriteButton(verseId: favouriteId, size: 30),
            ],
          ),
        ),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.border,
    required this.onTap,
    this.primary = false,
  });
  final String label;
  final Color border;
  final VoidCallback? onTap;

  /// Filled saffron: the one main action on the screen (Next).
  final bool primary;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      backgroundColor: primary ? Palette.saffron : Palette.surface,
      foregroundColor: primary ? Palette.ground : Palette.text,
      side: BorderSide(color: border, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(
        fontFamily: bodyFontOf(context),
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
    ),
    onPressed: onTap,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, textAlign: TextAlign.center),
    ),
  );
}
