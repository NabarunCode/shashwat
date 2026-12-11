import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/chapter_notes.dart';
import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/chapter_wheel.dart';
import '../widgets/first_use_hints.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/listen_button.dart';
import '../widgets/language_picker.dart';
import '../widgets/mode_switch.dart';
import '../widgets/picture_card.dart';
import '../widgets/pinch_text_size.dart';
import '../widgets/reading_controls.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/weekly_rhythm.dart';
import 'feelings_screen.dart';
import 'read_screen.dart';
import 'settings_screen.dart';
import 'simple_home.dart';
import 'verse_screen.dart';

/// Full mode: bottom bar with Today, Read and Feelings. Listen and Cards
/// join the bar on the build where they work (D23).
class FullHome extends StatefulWidget {
  const FullHome({super.key});

  @override
  State<FullHome> createState() => _FullHomeState();
}

class _FullHomeState extends State<FullHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = [
      TodayTab(onBrowse: () => setState(() => _tab = 1)),
      const ReadTab(),
      const FeelingsScreen(),
    ];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _tab, children: pages),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.wb_sunny_outlined),
              label: l10n.navToday,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              label: l10n.navRead,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border),
              label: l10n.navFeelings,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Today screen from design/Main.dc.html.
class TodayTab extends StatelessWidget {
  const TodayTab({super.key, this.onBrowse});

  /// Opens the Read tab (all chapters and verses).
  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final verse = library.today(
      state.now,
      state.firstLaunch,
      offset: state.todayOffset,
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat('EEE, d MMM', locale).format(state.now);

    final read = state.readVerses;
    // The wheel follows the reading path (D45): on the Wisdom path a
    // chapter is done when its Wisdom verses are read.
    final wisdom = state.wisdomOnly;
    int total(Chapter c) => wisdom
        ? (c.wisdomCount ??
              library.inChapter(c.number, wisdomOnly: true).length)
        : c.verseCount;
    final finished = <int>{
      for (final c in library.chapters)
        if (total(c) > 0 &&
            library.inChapter(c.number, wisdomOnly: wisdom).length >=
                total(c) &&
            library
                .inChapter(c.number, wisdomOnly: wisdom)
                .every((v) => read.contains(v.id)))
          c.number,
    };
    final current = verse.chapter;
    // Share of each chapter read, so the wheel moves from the first day.
    final progress = <int, double>{
      for (final c in library.chapters)
        if (total(c) > 0)
          c.number:
              library
                  .inChapter(c.number, wisdomOnly: wisdom)
                  .where((v) => read.contains(v.id))
                  .length /
              total(c),
    };
    final currentInfo = library.chapter(current);
    final currentRead = library
        .inChapter(current, wisdomOnly: wisdom)
        .where((v) => read.contains(v.id))
        .length;
    final lastId = state.lastVerseId;
    final lastOpen = lastId == null ? null : library.byId(lastId);
    // Only when it differs from today's verse, which is shown anyway.
    final lastVerse =
        lastOpen == null ||
            library.groupOf(verse).any((v) => v.id == lastOpen.id)
        ? null
        : lastOpen;
    final chapterName =
        library.chapter(current)?.displayName(lang) ??
        l10n.chapterTitle(context.digits(current));

    // Hints (D41) and pinch for text size (D41) on the Today screen.
    return FirstUseHints(
      place: HintPlace.fullHome,
      child: PinchTextSize(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
                            // Gotu has no Bengali letters.
                            fontFamily: lang == ContentLanguage.bn
                                ? bodyFontFor(lang)
                                : titleFont,
                            fontSize: 24,
                            height: 1.2,
                            color: Palette.saffron,
                          ),
                        ),
                      ),
                      Text(
                        date,
                        style: TextStyle(fontSize: 14, color: Palette.muted),
                      ),
                    ],
                  ),
                ),
                const LanguageButton(),
                const SizedBox(width: 8),
                const TextSizeButton(),
                const SizedBox(width: 8),
                SettingsButton(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // One tap to the big-text view, right on the home screen.
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => state.mode = AppMode.simple,
                icon: const Icon(Icons.text_fields, size: 18),
                label: Text(l10n.switchToSimple),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: Palette.surface,
                  foregroundColor: Palette.teal,
                  side: BorderSide(color: Palette.line),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            if (library.isSample) ...[
              const SizedBox(height: 8),
              Text(
                l10n.sampleNotice,
                style: TextStyle(fontSize: 12, color: Palette.muted),
              ),
            ],
            if (lastVerse != null) ...[
              const SizedBox(height: 10),
              _ContinueCard(verse: lastVerse),
            ],
            const SizedBox(height: 10),
            // Verse of the day (D48): swipe or Previous / Next move through
            // the daily list, one self-contained item at a time.
            GestureDetector(
              key: const ValueKey('daily-swipe'),
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -200) state.todayOffset += 1;
                if (v > 200) state.todayOffset -= 1;
              },
              child: AnimatedSwitcher(
                duration: reduceMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: TodayVerseCard(
                  key: ValueKey('daily-${verse.id}'),
                  verse: verse,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: BigButton(
                    key: const ValueKey('daily-previous'),
                    label: l10n.previousVerse,
                    border: Palette.line,
                    onTap: () => state.todayOffset -= 1,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BigButton(
                    key: const ValueKey('daily-next'),
                    label: l10n.nextVerse,
                    border: Palette.teal,
                    onTap: () => state.todayOffset += 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('browse'),
                        onTap: onBrowse,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              ChapterWheel(
                                finished: finished,
                                current: current,
                                progress: progress,
                                semanticLabel: l10n.chapterWheelLabel(
                                  finished.length,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: l10n.chaptersDone(
                                        context.digits(finished.length),
                                        context.digits(18),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: ' ${l10n.chaptersWord}\n'),
                                    TextSpan(
                                      text: l10n.nowChapter(chapterName),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Palette.muted,
                                      ),
                                    ),
                                    if (currentInfo != null &&
                                        currentInfo.verseCount > 0)
                                      TextSpan(
                                        text:
                                            '\n${l10n.versesReadOf(context.digits(currentRead), context.digits(total(currentInfo)))}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Palette.teal,
                                        ),
                                      ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.3,
                                ),
                              ),
                              if (onBrowse != null) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        l10n.browseVerses,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Palette.teal,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 18,
                                      color: Palette.teal,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (state.showRhythm) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                          child: WeeklyRhythm(
                            days: state.thisWeek(),
                            todayIndex: state.todayIndex,
                            startWeekday: state.weekStart.weekday,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Continue where you left off": the verse last open, one tap away.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.verse});
  final Verse verse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final group = library.groupOf(verse);
    final lang = AppScope.language(context);
    final meaning = textForGroup(group, TranslationMode.plain, lang).text;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Icon(Icons.bookmark_outline, color: Palette.teal, size: 28),
        title: Text(
          '${l10n.continueWhere} · ${context.verseLabel(group)}',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Palette.teal,
          ),
        ),
        subtitle: meaning == null
            ? null
            : Text(
                meaning,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: Palette.muted),
              ),
        trailing: Icon(Icons.chevron_right, color: Palette.muted),
        onTap: () => openVerse(context, group.first),
      ),
    );
  }
}

/// Today's verse card: picture, Sanskrit, translation mode switch, Listen,
/// Read the verse, and Continue the reading.
class TodayVerseCard extends StatelessWidget {
  const TodayVerseCard({super.key, required this.verse});

  final Verse verse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final mode = state.translationMode;
    final library = AppScope.library(context);
    final group = library.groupOf(verse);
    final readToday = group.every((v) => state.readVerses.contains(v.id));
    final tomorrow = library.today(
      state.now.add(const Duration(days: 1)),
      state.firstLaunch,
    );
    final shown = textForGroup(group, mode, lang);
    final id = context.verseLabel(group);
    String? joined(String? Function(Verse) f) {
      final parts = group.map(f).whereType<String>().toList();
      return parts.isEmpty ? null : parts.join('\n');
    }

    final devanagari = joined((v) => v.devanagari);
    final bengali = joined((v) => v.bengali);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              PictureCard(
                motif: verse.pictureMotif,
                seed: verse.id,
                semanticLabel: l10n.pictureLabel(id),
                chapter: verse.chapter,
              ),
              Positioned(
                left: 14,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.saffron,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    l10n.todayBadge(id),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Palette.ground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TranslationModeSwitch(
                  value: mode,
                  onChanged: (m) => state.translationMode = m,
                ),
                if (chapterNote(verse.chapter, lang) case final note?) ...[
                  const SizedBox(height: 8),
                  // Where we are in the story, so a verse like 1.46 is
                  // read in context (D23).
                  Text(
                    note,
                    key: const ValueKey('chapter-note'),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontStyle: FontStyle.italic,
                      color: Palette.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 90),
                  child: VerseTextView(text: shown, compact: true),
                ),
                if (devanagari != null || bengali != null) ...[
                  const SizedBox(height: 10),
                  SanskritBlock(
                    (lang == ContentLanguage.bn
                        ? bengali ?? devanagari
                        : devanagari ?? bengali)!,
                    style: TextStyle(
                      fontFamily: lang == ContentLanguage.bn && bengali != null
                          ? bodyFontFor(lang)
                          : titleFont,
                      fontSize: 16 * state.textScale,
                      height: 1.5,
                      color: Palette.sanskrit,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                // Read the verse is the main button; Listen sits under it.
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: TextStyle(
                      fontFamily: bodyFontOf(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => openVerse(context, group.first),
                  child: Text(l10n.readTheVerse, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 8),
                ListenButton(group: group),
                if (readToday) ...[
                  const SizedBox(height: 10),
                  Row(
                    key: const ValueKey('read-today'),
                    children: [
                      Icon(Icons.check_circle, size: 20, color: Palette.teal),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${l10n.readToday} · ${l10n.tomorrowVerse(context.verseLabel(library.groupOf(tomorrow)))}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Palette.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (verse.hasPassage) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 48),
                        foregroundColor: Palette.teal,
                        textStyle: TextStyle(
                          fontFamily: bodyFontOf(context),
                          fontSize: 15,
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      onPressed: () => openPassage(context, verse),
                      icon: const Icon(Icons.chevron_right, size: 18),
                      label: Text(
                        l10n.continueReading(
                          context.digits(verse.passageStart!),
                          context.digits(verse.passageEnd!),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void openPassage(BuildContext context, Verse verse) {
    final library = AppScope.library(context);
    // Asked for the full passage, so every verse in it shows, on the Wisdom
    // path too (D29). Back returns to where the reader was.
    final list = library.passageOf(verse);
    // Simple view (D44) goes to the first verse of the passage in Simple
    // view itself; Next then reads on through it.
    final simple = AppScope.state(context).mode == AppMode.simple;
    openVerse(
      context,
      simple ? list.first : verse,
      within: list,
      title: context.l10n.passageTitle(
        context.digits(verse.passageStart!),
        context.digits(verse.passageEnd!),
      ),
    );
  }
}
