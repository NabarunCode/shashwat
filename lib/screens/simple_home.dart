import 'dart:async';

import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/eighteen_days.dart';
import '../data/models.dart';
import '../data/verse_library.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/festival_card.dart';
import '../widgets/bleed.dart';
import '../widgets/first_use_hints.dart';
import '../audio/listen_controller.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/listen_button.dart';
import '../widgets/picture_card.dart';
import '../widgets/pinch_text_size.dart';
import '../widgets/reading_controls.dart';
import '../widgets/screen_shape.dart';
import '../widgets/side_picture.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/spoken_text.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/swipe_hint.dart';
import '../widgets/verse_frame.dart';
import 'eighteen_days_screen.dart';
import 'full_home.dart';
import 'read_screen.dart';
import 'verse_screen.dart';

/// Simple mode (design/Simple.dc.html): today's verse, its picture, the
/// meaning in one language, a big Listen, Previous and Next. Nothing else.
///
/// Each new day it opens on today's verse, with "Continue at 4.5" beside it
/// for the verse last read (D76; Settings > Advanced can turn this off and
/// open on the last verse instead).
///
/// Swiping moves to the next or previous verse like turning a page: the verse
/// follows the finger, the neighbour slides in beside it, and it settles with
/// a soft spring. Previous and Next play the same slide. The header (name,
/// date, language, text size, settings) stays put.
class SimpleHome extends StatefulWidget {
  const SimpleHome({super.key});

  @override
  State<SimpleHome> createState() => _SimpleHomeState();
}

class _SimpleHomeState extends State<SimpleHome> {
  /// One pager over the whole list (the passage or list being walked, else
  /// the reading path), like a photo gallery: a second flick works the
  /// moment the first lands, or even while it settles. Code 28 rebuilt a
  /// three-page pager after every swipe and ignored flicks until then.
  PageController? _controller;
  String? _listKey;
  List<List<Verse>> _pages = const [];

  /// The pinned row of buttons: the Full view tip sits above it (D120).
  final _controls = GlobalKey();

  /// Lets a flick during a settle chain on to the next page.
  final _chain = SwipeChain();

  /// The verse the pager shows; a change to the saved verse from anywhere
  /// else (Today, a chapter, a list) moves the pager there.
  String? _shownId;

  /// A step out of a passage, applied once the slide rests.
  VoidCallback? _afterSettle;

  /// Built pages, reused while the list, pager and today stay the same: a
  /// Next or swipe then rebuilds only the buttons, never the verses on
  /// screen mid-slide (each page still follows the settings it reads).
  final Map<int, Widget> _pageWidgets = {};
  Object? _pageWidgetsFor;

  /// 8 seconds on a page counts it as read, as on Full's screens (D23;
  /// review H3, 19 Dec 2026). Before, only Next or Listen to the end did.
  Timer? _readTimer;
  String? _readTimerFor;

  void _countReadAfter8s(List<Verse> group) {
    if (_readTimerFor == group.first.id) return;
    _readTimerFor = group.first.id;
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      final state = AppScope.state(context);
      if (group.every((v) => state.readVerses.contains(v.id))) return;
      for (final v in group) {
        state.markRead(v.id);
      }
    });
  }

  /// The last reminder tap handled: a new one closes any screen on top.
  int _reminderTaps = 0;

  @override
  void dispose() {
    _readTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// The pages for [key], built once: a passage or list keeps its own order
  /// (D29) with the next path verse after its end; otherwise the reading
  /// path. A verse off the path goes in its place by order.
  List<List<Verse>> _pagesFor(
    String key,
    VerseLibrary library,
    List<Verse> Function() source,
    Verse? afterEnd,
  ) {
    if (key == _listKey) return _pages;
    final pages = groupPages(library, source());
    if (afterEnd != null && !pages.any((g) => g.contains(afterEnd))) {
      pages.add(library.groupOf(afterEnd));
    }
    return pages;
  }

  /// The pager for [pages] resting on [index]; a new one only when the list
  /// changes or the saved verse moved without a swipe.
  PageController _pagerFor(String key, int index, String shownId) {
    final c = _controller;
    if (c != null && key == _listKey && shownId == _shownId) return c;
    if (c != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    }
    _listKey = key;
    _shownId = shownId;
    return _controller = PageController(initialPage: index);
  }

  /// Previous and Next on the phone's player (D92).
  List<Verse>? _turn(List<Verse> from, int by, {bool look = false}) {
    final controller = _controller;
    final to = _pages.indexWhere((g) => g.first.id == from.first.id) + by;
    if (!mounted || controller == null || !controller.hasClients) return null;
    if (to < 0 || to >= _pages.length) return null;
    if (!look) _chain.turnTo(context, controller, to);
    return _pages[to];
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final today = library.today(state.simpleNow);
    final last = state.lastVerseId;
    // A new day starts on today's verse, the last one offered as
    // "Continue at 4.5" (D76).
    final startsToday = state.simpleStartsToday(today.id);
    final verse = startsToday
        ? today
        : (last == null ? null : library.byId(last)) ?? today;
    final scope = state.simpleScope;
    final scoped = scope != null && scope.contains(verse.id);
    // A day of the 18 days ends with its last verse (D121).
    final day = scoped ? state.simpleDaysDay : null;
    // Inside a passage or list opened from Simple view, the pager walks
    // that list (every verse of a passage, D29); past its end it carries
    // on with the next path verse, and the reading path applies again.
    final scopeVerses = scoped
        ? [for (final id in scope) ?library.byId(id)]
        : const <Verse>[];
    final key = scoped
        ? 'scope|$day|${scope.join(',')}'
        : 'path|${state.wisdomOnly}';
    var pages = _pagesFor(
      key,
      library,
      () => scoped
          ? scopeVerses
          : library.pathVerses(wisdomOnly: state.wisdomOnly),
      scoped && scopeVerses.isNotEmpty && day == null
          ? library
                .nextGroup(scopeVerses.last, wisdomOnly: state.wisdomOnly)
                ?.first
          : null,
    );
    var index = pages.indexWhere((g) => g.any((v) => v.id == verse.id));
    if (index < 0) {
      final g = library.groupOf(verse);
      final at = pages.indexWhere((p) => p.first.order > g.first.order);
      index = at < 0 ? pages.length : at;
      pages = [...pages]..insert(index, g);
    }
    final group = pages[index];
    final shownId = group.first.id;
    _countReadAfter8s(group);
    if (state.reminderTaps != _reminderTaps) {
      _reminderTaps = state.reminderTaps;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      });
    }
    // "Read the full passage" (D87): start one page on and slide back, the
    // way Previous does, so the reader sees the verse change.
    final slideBack =
        state.simpleSlideBack &&
        !reduceMotion(context) &&
        index + 1 < pages.length &&
        !(key == _listKey && shownId == _shownId);
    state.simpleSlideBack = false;
    final controller = _pagerFor(key, slideBack ? index + 1 : index, shownId);
    if (slideBack) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        _chain.lastTarget = index;
        controller.animateToPage(
          index,
          duration: swipeDuration,
          curve: swipeCurve,
        );
      });
    }
    _pages = pages;
    final pagesFor = (controller, pages, today);
    if (pagesFor != _pageWidgetsFor) {
      _pageWidgets.clear();
      _pageWidgetsFor = pagesFor;
    }
    final hasPrev = index > 0;
    final hasNext = index < pages.length - 1;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Short form so the date always fits on one line ("Tue, 8 Dec").
    final date = DateFormat('EEE, d MMM', locale).format(state.simpleNow);

    /// A swipe or button moved the pager to [i]: save it straight away, so
    /// the next flick is never waiting for the last one to settle.
    void landed(int i, {bool settling = false}) {
      if (i < 0 || i >= _pages.length) return;
      final from = _pages.indexWhere((g) => g.first.id == _shownId);
      final to = _pages[i];
      if (to.first.id == _shownId) return;
      // Stepping out of a passage swaps the page list; wait until the
      // slide rests so the swap never cuts it short.
      final scope = state.simpleScope;
      if (scope != null && !scope.contains(to.first.id) && !settling) {
        _afterSettle = () => landed(i, settling: true);
        return;
      }
      _afterSettle = null;
      ListenScope.read(context)?.leave(to);
      _shownId = to.first.id;
      state.quietly(() {
        state.swipeHintSeen = true;
        // Moving on with Next counts the verse left behind as read (D23).
        if (from >= 0 && i > from) {
          for (final v in _pages[from]) {
            state.markRead(v.id);
          }
        }
        state.lastVerseId = to.first.id;
      });
      setState(() {});
    }

    // Buttons slide the pager the same way a swipe does, and chain too.
    void slideBy(int by) {
      if (!controller.hasClients) return;
      final target = _chain.stepFrom(controller, by, index);
      if (target < 0 || target >= _pages.length) return;
      _chain.lastTarget = target;
      if (reduceMotion(context)) {
        controller.jumpToPage(target);
        return;
      }
      controller.animateToPage(
        target,
        duration: swipeDuration,
        curve: swipeCurve,
      );
    }

    void goPrev() => slideBy(-1);
    void goNext() => slideBy(1);

    // Hints (D41) wait 10 s; the swipe hint (D30) always comes first.
    return FirstUseHints(
      place: HintPlace.simpleHome,
      child: BleedBackdrop(
        child: SpreadFrame(
          picture: SidePicture(
            controller: controller,
            chain: _chain,
            verseId: group.first.id,
            label: context.verseLabel(group),
            onPrev: hasPrev ? goPrev : null,
            onNext: hasNext ? goNext : null,
          ),
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Column(
                  children: [
                    // One header for both views (D56).
                    HomeHeader(date: date),
                    Expanded(
                      child: NotificationListener<ScrollEndNotification>(
                        onNotification: (n) {
                          // Only the pager itself (depth 0): once it rests, tell
                          // the other screens what changed while it moved.
                          if (n.depth == 0) {
                            final after = _afterSettle;
                            _afterSettle = null;
                            after?.call();
                            state.flush();
                          }
                          return false;
                        },
                        child: SwipeHint(
                          key: ValueKey('simple-hint-$key'),
                          controller: controller,
                          hasNext: hasNext,
                          // Two fingers change the text size (D41); one swipes.
                          child: VerseSteps(
                            onPrev: hasPrev ? goPrev : null,
                            onNext: hasNext ? goNext : null,
                            child: PinchTextSize(
                              child: _chain.listen(
                                child: PageView.builder(
                                  // A new pager (list changed, or Today) needs a new
                                  // scroll position: an old one would keep its place.
                                  key: ObjectKey(controller),
                                  controller: controller,
                                  // PageView's own snapping would override ours and
                                  // round from the in-flight position, so a quick
                                  // second flick was lost (code 28). Ours snaps.
                                  pageSnapping: false,
                                  physics: VersePagePhysics(chain: _chain),
                                  itemCount: _pages.length,
                                  onPageChanged: (i) => landed(i),
                                  itemBuilder: (context, i) =>
                                      _pageWidgets.putIfAbsent(
                                        i,
                                        () => SwipePageEffect(
                                          key: ValueKey(
                                            'simple-page-${_pages[i].first.id}',
                                          ),
                                          controller: controller,
                                          index: i,
                                          child: _SimpleVersePage(
                                            group: _pages[i],
                                            today: today,
                                          ),
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Divider(
                      key: _controls,
                      height: 1,
                      thickness: 1,
                      color: Palette.line,
                    ),
                    // The same spacing as every verse screen (D56).
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        VerseFrame.sideOf(context),
                        VerseFrame.controlsTop,
                        VerseFrame.sideOf(context),
                        // The links' own 48 dp give the room below (D73).
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Previous, Listen, Next in one row (D73). Sanskrit
                          // then the meaning; heard to the end counts as read.
                          VerseControls(
                            onPrev: hasPrev ? goPrev : null,
                            onNext: hasNext ? goNext : null,
                            listen: ListenButton(
                              big: true,
                              group: group,
                              turn: _turn,
                              // Today's verse plays on for 5 minutes, then
                              // what Next shows (D101, replacing one verse,
                              // D93); a list opened here stops at its own end.
                              playOn: day != null
                                  ? const PlayOn(
                                      chapterStops: false,
                                      ownList: true,
                                    )
                                  : group.any((v) => v.id == today.id)
                                  ? const PlayOn(
                                      chapterStops: false,
                                      timer: ListenController.dailyTimer,
                                    )
                                  : PlayOn(
                                      listEnd: scoped
                                          ? (next) =>
                                                !scope.contains(next.first.id)
                                          : null,
                                    ),
                            ),
                          ),
                          // Chapters and Full view, one tap each, under
                          // Listen (D23, D73).
                          // They slide away while reading down (D73).
                          _SimpleLinks(controls: _controls),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One verse (or linked group) as a page of the Simple pager: heading,
/// picture, meaning, Sanskrit and the passage link, scrolling on its own.
class _SimpleVersePage extends StatelessWidget {
  const _SimpleVersePage({required this.group, required this.today});
  final List<Verse> group;
  final Verse today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final verse = group.first;
    final size = VerseFrame.sanskritOf(context);
    final isToday = group.any((v) => v.id == today.id);
    // "Day 4 of 18" (D121): on the day's own verses, the way back to its
    // page; on today's verse, the day to read next.
    final ids = state.simpleDaysDay == null ? null : state.simpleScope;
    final inDay = ids != null && ids.contains(verse.id)
        ? state.simpleDaysDay
        : null;
    final day = inDay ?? (isToday && state.daysOn ? state.daysCurrent : null);
    final back = isToday && inDay == null ? state.continueFrom : null;
    // A verse of the 18 days: the day's button already leads back there.
    final backTo = day != null && eighteenDaysIds.contains(back) ? null : back;
    final id = context.verseLabel(group);
    final scripts = group.map((v) => v.sanskritFor(lang)).whereType<String>();
    final sanskrit = scripts.isEmpty ? null : scripts.join('\n');
    final meaning = textForGroup(group, TranslationMode.plain, lang);
    final speaker = verse.speakerLine != null && !meaning.isEmpty
        ? speakerLabel(context, verse.speaker)
        : null;
    final fallbackNote = meaning.isEmpty
        ? null
        : switch (meaning.fallbackFrom) {
            null => null,
            'en' => l10n.fallbackEnglish,
            _ => l10n.fallbackMode,
          };

    // The text fades out above the buttons, so it reads as "scroll for more"
    // rather than cut off.
    // Only while there is more below (D55).
    return PagePicture(
      verseId: verse.id,
      child: ScrollFade(
        builder: (controller) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            VerseFrame.sideOf(context),
            VerseFrame.gap,
            VerseFrame.sideOf(context),
            12,
          ),
          children: [
            ...verseTop(
              context,
              // On today's verse; on every page for readers who chose to
              // open where they left off, or they would never see it.
              card: isToday || !state.todayEachDay
                  ? FestivalCard(day: state.simpleNow)
                  : null,
              above: day != null && backTo != null
                  ? _ContinueLink(id: backTo)
                  : null,
              heading: VerseHeading(
                trailing: day != null
                    ? DayButton(day: day)
                    : backTo != null
                    ? _ContinueLink(id: backTo)
                    : null,
                // Today's verse, else the chapter it is in, as on the Full
                // verse screen (D73).
                label: isToday
                    ? l10n.todayLabel
                    : AppScope.library(context)
                              .chapter(verse.chapter)
                              ?.displayName(lang) ??
                          l10n.chapterTitle(context.digits(verse.chapter)),
                number: id,
                size: size,
                favouriteId: group.first.id,
                // A full 48 dp star for elders, as on the verse screen (D55).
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
            if (fallbackNote != null) ...[
              Text(
                fallbackNote,
                style: TextStyle(
                  fontSize: VerseFrame.noteSize,
                  color: Palette.mutedSoft,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (speaker != null) ...[
              Text(
                speaker,
                style: TextStyle(
                  // Grows with A+ up to 1.3x, as on Full (D80, D83).
                  fontSize:
                      14 * (state.textScale < 1.3 ? state.textScale : 1.3),
                  fontWeight: FontWeight.w600,
                  color: Palette.saffron,
                ),
              ),
              const SizedBox(height: 6),
            ],
            // The word being read lights up while Listen plays (D82).
            SpokenText(
              pieces: [
                SpokenPiece(
                  // The speaker is on its own line above (D83).
                  speaker != null
                      ? (meaning.text ?? '').replaceFirst(speakerPrefix, '')
                      : meaning.text ?? l10n.noTranslationYet,
                  plains: meaning.isEmpty ? null : plainsOf(group, lang),
                ),
              ],
              lang: lang.name,
              style: TextStyle(
                fontSize: VerseFrame.meaningOf(context),
                height: VerseFrame.meaningHeight,
                color: meaning.isEmpty ? Palette.muted : Palette.textBright,
              ),
            ),
            TranslationCredit(text: meaning, fontSize: VerseFrame.noteSize),
            if (inDay != null && group.any((v) => v.id == ids!.last))
              DayDoneLink(day: inDay),
            if (sanskrit != null) ...[
              const SizedBox(height: 16),
              SanskritBlock(
                sanskrit,
                style: TextStyle(
                  fontSize: VerseFrame.sanskritOf(context),
                  height: VerseFrame.sanskritHeight,
                  color: Palette.sanskrit,
                  fontFamily: lang == ContentLanguage.bn
                      ? bodyFontFor(lang)
                      : titleFont,
                ),
              ),
            ],
            // Goes to the passage's first verse (D44), so not shown on it.
            if (verse.hasPassage &&
                !group.any((v) => v.id == verse.passageStart)) ...[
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
            // Big text: Full view moves here (D68).
            if (VerseFrame.linkAtEnd(context, whenShort: false)) ...[
              const SizedBox(height: 8),
              _toFullLink(context),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// The verse heading always takes the same two lines, a small label and the
/// verse number, so moving between a single verse and a long group like
/// 1.26 to 1.30 never pushes the screen down. A long number shrinks to fit.
class VerseHeading extends StatelessWidget {
  const VerseHeading({
    super.key,
    this.trailing,
    required this.label,
    required this.number,
    required this.size,
    required this.favouriteId,
    this.minNumberRow = 0,
  });
  final String label;

  /// Beside the label, right-aligned: Simple's "Continue at 4.5" (D76).
  final Widget? trailing;

  /// The number row's least height. The Full verse page asks for 48, so its
  /// star stays a full tap target (it was 48 in that page's app bar, D23).
  final double minNumberRow;
  final String number;
  final double size;
  final String favouriteId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          // 48 while a link sits beside the label, so it is a full tap
          // target (D23).
          height: trailing == null ? 36 : 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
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
              ?trailing,
            ],
          ),
        ),
        SizedBox(
          height: max((size + 6) * 1.35, minNumberRow),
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
              // Share as a picture (D60), then the star.
              ShareVerseButton(verseId: favouriteId),
              FavouriteButton(verseId: favouriteId, size: 30),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Continue at 4.5" beside "Today's verse" on a new day's first open
/// (D76): back to where the reader was. Gone once they move or tap it.
class _ContinueLink extends StatelessWidget {
  const _ContinueLink({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final verse = library.byId(id);
    if (verse == null) return const SizedBox.shrink();
    return TextButton(
      key: const ValueKey('simple-continue'),
      style: TextButton.styleFrom(
        foregroundColor: Palette.teal,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: TextStyle(fontFamily: bodyFontOf(context), fontSize: 17),
      ),
      onPressed: () {
        ListenScope.read(context)?.stop();
        state.takeContinue();
      },
      child: Text(
        context.l10n.continueAt(context.verseLabel(library.groupOf(verse))),
      ),
    );
  }
}

class _SimpleLinks extends StatelessWidget {
  const _SimpleLinks({required this.controls});
  final GlobalKey controls;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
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
                // The page names itself under Back,
                // like Full's Read tab (D65).
                builder: (_) =>
                    Scaffold(appBar: AppBar(), body: const ReadTab()),
              ),
            ),
            icon: const Icon(Icons.list_alt, size: 22),
            label: Text(l10n.chaptersButton),
          ),
        ),
        // Big text: at the end of the page instead (D68).
        if (!VerseFrame.linkAtEnd(context, whenShort: false))
          Expanded(child: _toFullLink(context, clearOf: controls)),
      ],
    );
  }
}

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.border,
    required this.onTap,
    this.primary = false,
    this.icon,
  });

  /// The label; with [icon] it is the tooltip and what TalkBack reads
  /// (D73: Previous and Next are arrows either side of Listen).
  final String label;
  final IconData? icon;
  final Color border;
  final VoidCallback? onTap;

  /// Filled saffron: the one main action on the screen (Next).
  final bool primary;

  /// The arrow buttons' width: square, as tall as Listen's row.
  static const arrowSize = 56.0;

  @override
  Widget build(BuildContext context) {
    final button = _button(context);
    if (icon == null) return button;
    // The tooltip is also what TalkBack reads with "button".
    return Tooltip(
      message: label,
      child: SizedBox.square(dimension: arrowSize, child: button),
    );
  }

  Widget _button(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      padding: icon == null ? null : EdgeInsets.zero,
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
    child: icon != null
        ? Icon(icon, size: 34)
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, textAlign: TextAlign.center),
          ),
  );
}

/// Previous, Listen, Next in one row (D73): two square arrows either side
/// of Listen, Next filled saffron. One row on every verse screen, both
/// views, so the verse gets the room of a second row.
class VerseControls extends StatelessWidget {
  const VerseControls({
    super.key,
    required this.onPrev,
    required this.onNext,
    required this.listen,
    this.prevKey,
    this.nextKey,
  });
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final Widget listen;
  final Key? prevKey;
  final Key? nextKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        BigButton(
          key: prevKey,
          label: l10n.previousVerse,
          icon: Icons.chevron_left_rounded,
          border: Palette.outline,
          onTap: onPrev,
        ),
        const SizedBox(width: 10),
        Expanded(child: listen),
        const SizedBox(width: 10),
        BigButton(
          key: nextKey,
          label: l10n.nextVerse,
          icon: Icons.chevron_right_rounded,
          border: Palette.saffron,
          primary: true,
          onTap: onNext,
        ),
      ],
    );
  }
}

/// Simple to Full keeps the verse on screen (D78, 19 Dec 2026): today's
/// verse lands on Daily verse; any other opens its Full page, with the bar.
/// A tip points at it once, on day 3 (D120).
Widget _toFullLink(BuildContext context, {GlobalKey? clearOf}) => HintTarget(
  kind: HintKind.fullView,
  clearOf: clearOf,
  child: ViewLink(
    toSimple: false,
    before: () =>
        simpleToFull(AppScope.state(context), AppScope.library(context)),
  ),
);

/// Simple to Full, from the link or Settings (D78): the verse Simple shows
/// opens as Full's verse page unless it is today's daily item.
void simpleToFull(AppState state, VerseLibrary library) {
  final today = library.today(state.simpleNow);
  final last = state.lastVerseId;
  final shown = state.continueFrom != null || last == null ? null : last;
  state.fullOpensAt =
      shown == null || library.groupOf(today).any((v) => v.id == shown)
      ? null
      : shown;
}
