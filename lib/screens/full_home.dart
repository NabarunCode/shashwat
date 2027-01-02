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
import '../widgets/festival_card.dart';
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
import '../widgets/screen_shape.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/side_picture.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/verse_frame.dart';
import '../widgets/weekly_rhythm.dart';
import 'eighteen_days_screen.dart';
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
    final sideways = ScreenShape.of(context) == ScreenShape.sideways;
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
              // On a tablet held sideways the bar is at the side (D109).
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sideways) const FullSideBar(),
                  Expanded(
                    key: const ValueKey('full-tabs'),
                    child: SafeArea(
                      left: !sideways,
                      child: IndexedStack(index: tab, children: pages),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: sideways
                  ? null
                  : const HidingNavBar(child: FullNavBar()),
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

class _TodayTabState extends State<TodayTab> {
  /// Verse of the day (D48): how far Previous, Next or a swipe has moved
  /// through the daily list.
  final _offset = ValueNotifier<int>(0);

  /// The daily list as pages, like every other verse screen: page [_base]
  /// is today's item, and the list runs on both ways. Each new item is laid
  /// over the last like a page (D81); before 19 Dec this tab slid its one
  /// card out and the next one in, leaving the screen half empty.
  static const _base = 100000;
  final _pager = PageController(initialPage: _base);
  final _chain = SwipeChain();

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
        if (!mounted) return;
        _offset.value = steps;
        if (_pager.hasClients) _pager.jumpToPage(_base + steps);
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
    _pager.dispose();
    super.dispose();
  }

  /// Previous and Next slide the pages the way a swipe does, and chain
  /// like it too (D54). "Remove animations" just steps.
  void _go(int dir) {
    if (!_pager.hasClients) return;
    final target = _chain.stepFrom(_pager, dir, _base + _offset.value);
    _chain.lastTarget = target;
    if (reduceMotion(context)) {
      _pager.jumpToPage(target);
      return;
    }
    _pager.animateToPage(target, duration: swipeDuration, curve: swipeCurve);
  }

  /// The verses on page [i].
  List<Verse> _groupAt(int i) {
    final library = AppScope.library(context);
    final now = AppScope.state(context).now;
    return library.groupOf(library.today(now, offset: i - _base));
  }

  /// Previous and Next on the phone's player (D92).
  List<Verse>? _turn(List<Verse> from, int by, {bool look = false}) {
    if (!mounted || !_pager.hasClients) return null;
    final here = _base + _offset.value;
    if (look && from.isNotEmpty) {
      // Looking ahead from a page not on screen (Listen fetching the next
      // verses, D101): step from that page, not from the one shown.
      for (var d = 1; d <= 8; d++) {
        for (final i in [here + d, here - d]) {
          if (_groupAt(i).first.id == from.first.id) return _groupAt(i + by);
        }
      }
    }
    final to = _chain.stepFrom(_pager, by, here);
    if (!look) _chain.turnTo(context, _pager, to);
    return _groupAt(to);
  }

  /// A swipe or button landed on page [i].
  void _landed(int i) {
    // Listen belongs to the verse on screen, as in Simple view: a step
    // stops it, so the old verse never plays under a new card.
    ListenScope.read(context)?.leave(_groupAt(i));
    _offset.value = i - _base;
    _precacheAround(i - _base);
  }

  /// Decodes the pictures either side, so the next page shows at once.
  void _precacheAround(int step) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    for (final o in [1, -1]) {
      final v = library.today(state.now, offset: step + o);
      final asset = cardImageAsset(v.id) ?? muralAsset(v.id);
      if (asset != null) precacheImage(AssetImage(asset), context);
    }
  }

  bool _precached = false;

  @override
  Widget build(BuildContext context) {
    final onBrowse = widget.onBrowse;
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    _followDayAndReminder(state, library);
    if (!_precached) {
      _precached = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _precacheAround(_offset.value);
      });
    }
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

    // The chapter wheel and weekly rhythm under the verse; the same on
    // every page, so a page laid on top carries its own copy.
    final wheelRow = IntrinsicHeight(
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
                    : ScreenShape.of(context) == ScreenShape.sideways
                    ? () {
                        // Its verses show beside the chapters (D109).
                        openPane.value = current;
                        fullTab.value = 1;
                      }
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChapterScreen(chapter: currentInfo),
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
                        semanticLabel: l10n.chapterWheelLabel(finished.length),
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
                        style: const TextStyle(fontSize: 14, height: 1.3),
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
    );

    // Hints (D41) and pinch for text size (D41) on the Today screen.
    return FirstUseHints(
      place: HintPlace.fullHome,
      child: SpreadFrame(
        picture: ValueListenableBuilder<int>(
          valueListenable: _offset,
          builder: (context, step, _) {
            final group = _groupAt(_base + step);
            return SidePicture(
              controller: _pager,
              chain: _chain,
              verseId: group.first.id,
              label: context.verseLabel(group),
              onPrev: () => _go(-1),
              onNext: () => _go(1),
            );
          },
        ),
        child: Column(
          children: [
            // The same header as Simple view, pinned above the pages as
            // there (D56).
            HomeHeader(date: date),
            Expanded(
              // Two fingers change the text size (D41); one swipes (D48).
              child: VerseSteps(
                onPrev: () => _go(-1),
                onNext: () => _go(1),
                child: PinchTextSize(
                  child: _chain.listen(
                    child: PageView.builder(
                      key: const ValueKey('daily-swipe'),
                      controller: _pager,
                      // Our physics snaps, as on every verse screen (code 28).
                      pageSnapping: false,
                      physics: VersePagePhysics(chain: _chain),
                      onPageChanged: _landed,
                      itemBuilder: (context, i) => SwipePageEffect(
                        key: ValueKey('daily-page-$i'),
                        controller: _pager,
                        index: i,
                        child: _DailyPage(
                          step: i - _base,
                          sampleNotice: library.isSample
                              ? l10n.sampleNotice
                              : null,
                          below: wheelRow,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Previous, Next and Listen stay put under the scroll, in the
            // same order and sizes as Simple view and the verse screen
            // (D55), so the three verse screens work the same way.
            Divider(height: 1, thickness: 1, color: Palette.line),
            DailyControls(offset: _offset, onStep: _go, turn: _turn),
          ],
        ),
      ),
    );
  }
}

/// Verse of the day's Previous, Next and Listen, pinned above the bar like
/// Simple view's (D55). Listen follows the card on screen.
class DailyControls extends StatelessWidget {
  const DailyControls({
    super.key,
    required this.offset,
    required this.onStep,
    this.turn,
  });

  final ValueNotifier<int> offset;
  final void Function(int dir) onStep;
  final ListenTurn? turn;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    // One row like every verse screen (D73); the view link under it.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        VerseFrame.sideOf(context),
        VerseFrame.controlsTop,
        VerseFrame.sideOf(context),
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
                return ListenButton(
                  big: true,
                  group: library.groupOf(verse),
                  turn: turn,
                  // Plays on through the daily list for 5 minutes (D101).
                  playOn: const PlayOn(
                    chapterStops: false,
                    timer: ListenController.dailyTimer,
                  ),
                );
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

/// One item of Verse of the day (D48) as a page: the card, then the
/// chapter wheel row, scrolling on its own like Simple view's pages.
/// Previous / Next sit in [DailyControls].
class _DailyPage extends StatelessWidget {
  const _DailyPage({
    required this.step,
    required this.below,
    this.sampleNotice,
  });

  /// Steps from today's item.
  final int step;
  final Widget below;
  final String? sampleNotice;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final verse = AppScope.library(context).today(state.now, offset: step);
    return PagePicture(
      verseId: verse.id,
      child: ScrollFade(
        builder: (controller) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            VerseFrame.sideOf(context),
            VerseFrame.gap,
            VerseFrame.sideOf(context),
            16,
          ),
          children: [
            if (sampleNotice != null) ...[
              Text(
                sampleNotice!,
                style: TextStyle(fontSize: 12, color: Palette.muted),
              ),
              const SizedBox(height: 8),
            ],
            TodayVerseCard(
              key: ValueKey('daily-${verse.id}'),
              verse: verse,
              stepped: step != 0,
            ),
            const SizedBox(height: 12),
            below,
          ],
        ),
      ),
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
    // Noon of the next calendar day: adding 24 hours can stay on the same
    // date where clocks go back for daylight saving (review M2).
    final now = state.now;
    final tomorrow = library.today(
      DateTime(now.year, now.month, now.day + 1, 12),
    );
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
        ...verseTop(
          context,
          card: stepped ? null : FestivalCard(day: now),
          heading: VerseHeading(
            // The Gita in 18 days, once started (D121).
            trailing: !stepped && state.daysOn && state.daysCurrent != null
                ? DayButton(day: state.daysCurrent!)
                : null,
            label: stepped ? l10n.verseLabel : l10n.todayLabel,
            number: id,
            size: VerseFrame.sanskritOf(context),
            favouriteId: group.first.id,
            minNumberRow: 48,
          ),
          picture: PictureArrows(
            child: PictureCard(
              motif: verse.pictureMotif,
              seed: verse.id,
              semanticLabel: l10n.pictureLabel(id),
              borderRadius: BorderRadius.circular(VerseFrame.pictureRadius),
              chapter: verse.chapter,
            ),
          ),
        ),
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
              fontSize: VerseFrame.sanskritOf(context),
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
