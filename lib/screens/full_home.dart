import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/card_images.dart';
import '../data/daily_verses.dart';
import '../data/models.dart';
import '../data/mural_images.dart';
import '../data/verse_library.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/bleed.dart';
import '../widgets/chapter_wheel.dart';
import '../widgets/first_use_hints.dart';
import '../widgets/full_nav_bar.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/listen_button.dart';
import '../widgets/mode_switch.dart';
import '../widgets/picture_card.dart';
import '../widgets/pinch_text_size.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/verse_frame.dart';
import '../widgets/weekly_rhythm.dart';
import 'feelings_screen.dart';
import 'read_screen.dart';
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
  @override
  void initState() {
    super.initState();
    // Full view opens on Today.
    fullTab.value = 0;
    // From Simple view on another verse: that verse's page, with the bar,
    // over the Read tab (D78, 19 Dec 2026).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppScope.state(context);
      final id = state.fullOpensAt;
      state.fullOpensAt = null;
      final verse = id == null ? null : AppScope.library(context).byId(id);
      if (verse == null) return;
      // A reading verse: the bar marks Read, and Back lands on Read.
      fullTab.value = 1;
      openVerse(context, verse);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayTab(onBrowse: () => fullTab.value = 1),
      const ReadTab(),
      const FeelingsScreen(),
    ];
    return ValueListenableBuilder<int>(
      valueListenable: fullTab,
      // The phone's Back on Read or Feelings goes to Daily verse; only
      // Daily verse leaves the app (D87, 19 Dec 2026: Back from the
      // chapter list closed the app).
      builder: (context, tab, _) => PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) fullTab.value = 0;
        },
        child: BleedBackdrop(
          // Only Today shows its picture; the other tabs keep it mounted.
          enabled: tab == 0,
          // The bar slides away while reading down (D73).
          child: AutoHideLinks(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: IndexedStack(index: tab, children: pages),
              ),
              bottomNavigationBar: const HidingNavBar(child: FullNavBar()),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Today screen from design/Main.dc.html.
class TodayTab extends StatefulWidget {
  const TodayTab({super.key, this.onBrowse});

  /// Opens the Read tab (all chapters and verses).
  final VoidCallback? onBrowse;

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab>
    with SingleTickerProviderStateMixin {
  /// Verse of the day (D48): how far Previous, Next or a swipe has moved
  /// through the daily list, and the card's sideways slide in pixels.
  final _offset = ValueNotifier<int>(0);
  late final _slide = AnimationController.unbounded(vsync: this);

  /// A step still owed while the card slides out, and a counter that lets
  /// a newer swipe or tap cut an older slide short.
  int _owed = 0;
  int _gen = 0;

  /// The day the steps belong to: a new day starts on its own verse again,
  /// even with the app left open overnight (review M7).
  int? _offsetDay;

  /// The last reminder tap handled (review H2).
  int _reminderTaps = 0;

  /// Before each build: back to today on a new day, or to the reminder's
  /// verse after a tap on it (any screen on top closes).
  void _followDayAndReminder(AppState state, VerseLibrary library) {
    final day = VerseLibrary.dayNumber(state.now);
    final newDay = _offsetDay != null && _offsetDay != day;
    _offsetDay = day;
    int? to = newDay ? 0 : null;
    if (state.reminderTaps != _reminderTaps) {
      _reminderTaps = state.reminderTaps;
      to = _stepsTo(state.reminderVerse, library.today(state.now).id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        fullTab.value = 0;
        Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
    if (to != null && to != _offset.value) {
      final steps = to;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _offset.value = steps;
      });
    }
  }

  /// Steps through the daily list from [from] to [id], the short way round.
  static int _stepsTo(String? id, String from) {
    final n = dailyVerseIds.length;
    final i = dailyVerseIds.indexOf(id ?? '');
    final j = dailyVerseIds.indexOf(from);
    if (i < 0 || j < 0) return 0;
    var d = (i - j) % n;
    if (d > n ~/ 2) d -= n;
    return d;
  }

  @override
  void dispose() {
    _offset.dispose();
    _slide.dispose();
    super.dispose();
  }

  double get _width => context.size?.width ?? 400;

  /// Finishes any slide at once, so a new flick or tap is never ignored
  /// while the last one settles (swipes chain like a gallery).
  void _settleNow() {
    _gen++;
    _slide.stop();
    if (_owed != 0) {
      _offset.value += _owed;
      _owed = 0;
    }
    _slide.value = 0;
  }

  /// Slides the card out, steps, and slides the next one in from the other
  /// side, like Simple view's pages (D25). "Remove animations" just steps.
  Future<void> _go(int dir, {bool fromDrag = false}) async {
    if (!fromDrag) _settleNow();
    // Listen belongs to the verse on screen, as in Simple view: a step
    // stops it, so the old verse never plays under a new card.
    ListenScope.read(context)?.stop();
    if (reduceMotion(context)) {
      _settleNow();
      _offset.value += dir;
      return;
    }
    final gen = ++_gen;
    _owed = dir;
    try {
      await _slide
          .animateTo(
            -dir * _width,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeIn,
          )
          .orCancel;
    } on TickerCanceled {
      return; // a newer swipe settled this one
    }
    if (gen != _gen) return;
    _owed = 0;
    _offset.value += dir;
    _slide.value = dir * _width;
    try {
      await _slide
          .animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          )
          .orCancel;
    } on TickerCanceled {
      // A newer swipe took over; it already put the card in place.
    }
  }

  void _dragStart(DragStartDetails d) => _settleNow();

  void _dragUpdate(DragUpdateDetails d) {
    if (reduceMotion(context)) return;
    _slide.value += d.delta.dx;
  }

  void _dragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final x = _slide.value;
    if (v < -300 || x < -_width / 4) {
      return unawaited(_go(1, fromDrag: true));
    }
    if (v > 300 || x > _width / 4) {
      return unawaited(_go(-1, fromDrag: true));
    }
    _slide.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final onBrowse = widget.onBrowse;
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    _followDayAndReminder(state, library);
    final verse = library.today(state.now);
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
    // "Now" is the chapter the reader is in, not the daily verse's
    // (review M8): the last verse read, else today's.
    final last = state.lastVerseId;
    final current =
        (last == null ? null : library.byId(last))?.chapter ?? verse.chapter;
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
    final chapterName =
        library.chapter(current)?.displayName(lang) ??
        l10n.chapterTitle(context.digits(current));

    // Hints (D41) and pinch for text size (D41) on the Today screen.
    return FirstUseHints(
      place: HintPlace.fullHome,
      child: PinchTextSize(
        // A swipe anywhere on the tab steps the verse (D48), as in Simple.
        child: GestureDetector(
          key: const ValueKey('daily-swipe'),
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          child: Column(
            children: [
              // The same header as Simple view, pinned above the scroll
              // as there (D56).
              HomeHeader(date: date),
              Expanded(
                child: ScrollFade(
                  builder: (controller) => ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(
                      VerseFrame.side,
                      VerseFrame.gap,
                      VerseFrame.side,
                      16,
                    ),
                    children: [
                      if (library.isSample) ...[
                        Text(
                          l10n.sampleNotice,
                          style: TextStyle(fontSize: 12, color: Palette.muted),
                        ),
                        const SizedBox(height: 8),
                      ],
                      VerseSteps(
                        onPrev: () => _go(-1),
                        onNext: () => _go(1),
                        child: DailyVerse(
                          offset: _offset,
                          slide: _slide,
                          onStep: _go,
                        ),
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
                                  // The wheel opens the chapter you are in; the
                                  // Read tab is already in the bar (D55).
                                  onTap: currentInfo == null
                                      ? onBrowse
                                      : () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ChapterScreen(
                                              chapter: currentInfo,
                                            ),
                                          ),
                                        ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      children: [
                                        ChapterWheel(
                                          finished: finished,
                                          current: current,
                                          progress: progress,
                                          // A newly finished chapter's spoke
                                          // draws itself once (D61).
                                          seen: state.wheelSeen,
                                          onSeen: (f) => state.wheelSeen = f,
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
                                                  context.digits(
                                                    finished.length,
                                                  ),
                                                  context.digits(18),
                                                ),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              TextSpan(
                                                text: ' ${l10n.chaptersWord}\n',
                                              ),
                                              TextSpan(
                                                text: l10n.nowChapter(
                                                  chapterName,
                                                ),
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
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      14,
                                      12,
                                      14,
                                    ),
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
              ),
              // Previous, Next and Listen stay put under the scroll, in the
              // same order and sizes as Simple view and the verse screen
              // (D55), so the three verse screens work the same way.
              Divider(height: 1, thickness: 1, color: Palette.line),
              DailyControls(offset: _offset, onStep: _go),
            ],
          ),
        ),
      ),
    );
  }
}

/// Verse of the day's Previous, Next and Listen, pinned above the bar like
/// Simple view's (D55). Listen follows the card on screen.
class DailyControls extends StatelessWidget {
  const DailyControls({super.key, required this.offset, required this.onStep});

  final ValueNotifier<int> offset;
  final void Function(int dir) onStep;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    // One row like every verse screen (D73); the view link under it.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        VerseFrame.side,
        VerseFrame.controlsTop,
        VerseFrame.side,
        // The link's own 48 dp give the room below (D73).
        VerseFrame.linkAtEnd(context) ? VerseFrame.controlsBottom : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VerseControls(
            prevKey: const ValueKey('daily-previous'),
            nextKey: const ValueKey('daily-next'),
            onPrev: () => onStep(-1),
            onNext: () => onStep(1),
            listen: ValueListenableBuilder<int>(
              valueListenable: offset,
              builder: (context, step, _) {
                final verse = library.today(state.now, offset: step);
                // For Settings' view switch (D78).
                state.dailyShown = verse.id;
                return ListenButton(big: true, group: library.groupOf(verse));
              },
            ),
          ),
          // The view link under Listen (D55, D73); at big text or on a
          // short phone it ends the card instead (D68, D71).
          if (!VerseFrame.linkAtEnd(context))
            ViewLink(
              key: const ValueKey('full-to-simple'),
              toSimple: true,
              // Simple opens on the daily item on screen (D78).
              before: () => _dailyToSimple(
                state,
                library.today(state.now, offset: offset.value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Verse of the day (D48): the card (Previous / Next sit in [DailyControls]). The step and the
/// slide live in [TodayTab]'s notifiers, so a step rebuilds only this card
/// (not every screen) and a drag moves it without rebuilding at all. The
/// pictures either side are decoded ahead so the next card shows at once.
class DailyVerse extends StatelessWidget {
  const DailyVerse({
    super.key,
    required this.offset,
    required this.slide,
    required this.onStep,
  });

  final ValueNotifier<int> offset;
  final Animation<double> slide;
  final void Function(int dir) onStep;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    return ValueListenableBuilder<int>(
      valueListenable: offset,
      builder: (context, step, _) {
        Verse at(int o) => library.today(state.now, offset: step + o);
        final verse = at(0);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          for (final v in [at(1), at(-1)]) {
            final asset = cardImageAsset(v.id) ?? muralAsset(v.id);
            if (asset != null) precacheImage(AssetImage(asset), context);
          }
        });
        return Column(
          children: [
            Builder(
              builder: (context) {
                final card = AnimatedBuilder(
                  animation: slide,
                  builder: (context, child) {
                    // The full-bleed picture follows the slide (D63).
                    Bleed.maybeOf(context)?.repaint();
                    return Transform.translate(
                      offset: Offset(slide.value, 0),
                      child: child,
                    );
                  },
                  child: RepaintBoundary(
                    child: TodayVerseCard(
                      key: ValueKey('daily-${verse.id}'),
                      verse: verse,
                      stepped: step != 0,
                    ),
                  ),
                );
                // Smooth height change between cards; "Remove animations"
                // skips it (a zero-length AnimatedSize trips over itself).
                return reduceMotion(context)
                    ? card
                    : AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.topCenter,
                        child: card,
                      );
              },
            ),
          ],
        );
      },
    );
  }
}

/// "Continue where you left off": the verse last open, one tap away.
/// "Continue where you left off · 4.5": at the top of Full's Read tab
/// (D68), so Daily verse stays about today.
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.verse});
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
/// and Continue the reading. The verse counts as read after 8 seconds on
/// screen, as on every verse screen (D23, D55).
class TodayVerseCard extends StatefulWidget {
  const TodayVerseCard({super.key, required this.verse, this.stepped = false});

  final Verse verse;

  /// True once Previous, Next or a swipe moved off today's item (D48): the
  /// badge then shows the plain verse number. There is no button back to
  /// today: Previous does that, and the item is self-contained (D55).
  final bool stepped;

  @override
  State<TodayVerseCard> createState() => _TodayVerseCardState();

  static void openPassage(BuildContext context, Verse verse) {
    final library = AppScope.library(context);
    // Asked for the full passage, so every verse in it shows, on the Wisdom
    // path too (D29). Back returns to where the reader was.
    final list = library.passageOf(verse);
    // Simple view (D44) goes to the first verse of the passage in Simple
    // view itself; Next then reads on through it.
    final simple = AppScope.state(context).mode == AppMode.simple;
    // Simple: slide back to it like Previous, so the jump shows (D87).
    if (simple) AppScope.state(context).simpleSlideBack = true;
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

class _TodayVerseCardState extends State<TodayVerseCard> {
  Timer? _readTimer;

  @override
  void initState() {
    super.initState();
    // Same rule as the verse screen (D23): 8 seconds on the verse is a read.
    // The card is keyed per verse, so a step starts a fresh count.
    _readTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      final state = AppScope.state(context);
      final group = AppScope.library(context).groupOf(widget.verse);
      if (group.every((v) => state.readVerses.contains(v.id))) return;
      for (final v in group) {
        state.markRead(v.id);
      }
    });
  }

  @override
  void dispose() {
    _readTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final verse = widget.verse;
    final stepped = widget.stepped;
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final mode = modeIn(state.translationMode, lang);
    final library = AppScope.library(context);
    final group = library.groupOf(verse);
    final readToday = group.every((v) => state.readVerses.contains(v.id));
    final tomorrow = library.today(state.now.add(const Duration(days: 1)));
    final shown = textForGroup(group, mode, lang);
    final id = context.verseLabel(group);
    String? joined(String? Function(Verse) f) {
      final parts = group.map(f).whereType<String>().toList();
      return parts.isEmpty ? null : parts.join('\n');
    }

    final devanagari = joined((v) => v.devanagari);
    final bengali = joined((v) => v.bengali);

    // No card around it (D56): the verse sits on the page as in Simple
    // view and on the verse screen.
    return Column(
      key: const ValueKey('daily-verse'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The same heading as Simple view (D55). No tag on the picture: it
        // looked like a button and repeated the bar's label.
        VerseHeading(
          label: stepped ? l10n.verseLabel : l10n.todayLabel,
          number: id,
          size: state.simpleTextSize,
          favouriteId: group.first.id,
          minNumberRow: 48,
        ),
        const SizedBox(height: VerseFrame.gap),
        PictureArrows(
          child: PictureCard(
            motif: verse.pictureMotif,
            seed: verse.id,
            semanticLabel: l10n.pictureLabel(id),
            borderRadius: BorderRadius.circular(VerseFrame.pictureRadius),
            chapter: verse.chapter,
          ),
        ),
        const SizedBox(height: VerseFrame.gap),
        // The meaning first, right under the picture as in Simple; the
        // translation switch under it (D55). Same size and credit line as
        // Simple (D56).
        VerseTextView(text: shown, plains: plainsOf(group, lang), lang: lang),
        const SizedBox(height: VerseFrame.gap),
        TranslationModeSwitch(
          value: mode,
          onChanged: (m) => state.translationMode = m,
        ),
        if (devanagari != null || bengali != null) ...[
          const SizedBox(height: 16),
          SanskritBlock(
            (lang == ContentLanguage.bn
                ? bengali ?? devanagari
                : devanagari ?? bengali)!,
            style: TextStyle(
              fontFamily: lang == ContentLanguage.bn && bengali != null
                  ? bodyFontFor(lang)
                  : titleFont,
              fontSize: VerseFrame.sanskrit(state),
              height: VerseFrame.sanskritHeight,
              color: Palette.sanskrit,
            ),
          ),
        ],
        // No "Read the verse" (D55): the verse is already here. Listen
        // sits with Previous and Next under the scroll, as in Simple.
        // Word meanings and the star are one tap away on the verse
        // screen, through "Read the full passage".
        if (readToday && !stepped) ...[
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
        // Same look and words as Simple view's link (D55).
        if (verse.hasPassage) ...[
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('daily-passage'),
            style: TextButton.styleFrom(
              foregroundColor: Palette.teal,
              minimumSize: const Size.fromHeight(48),
              textStyle: TextStyle(
                fontFamily: bodyFontOf(context),
                fontSize: 17,
              ),
            ),
            onPressed: () => TodayVerseCard.openPassage(context, verse),
            child: Text(
              l10n.readFullPassage(
                context.digits(verse.passageStart!),
                context.digits(verse.passageEnd!),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        // Big text or a short phone: the view link moves here (D68, D71).
        if (VerseFrame.linkAtEnd(context)) ...[
          const SizedBox(height: 8),
          ViewLink(
            key: const ValueKey('full-to-simple'),
            toSimple: true,
            before: () => _dailyToSimple(AppScope.state(context), verse),
          ),
        ],
      ],
    );
  }
}

/// Full's Daily verse to Simple view: Simple shows the same item (D78,
/// 19 Dec 2026). Before, it showed the last verse read elsewhere.
void _dailyToSimple(AppState state, Verse verse) =>
    dailyToSimple(state, verse.id);

/// Simple view opens on [id], outside any list (D78).
void dailyToSimple(AppState state, String id) {
  state.simpleScope = null;
  state.continueFrom = null;
  state.lastVerseId = id;
}
