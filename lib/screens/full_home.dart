import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/card_images.dart';
import '../data/models.dart';
import '../data/mural_images.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/chapter_wheel.dart';
import '../widgets/first_use_hints.dart';
import '../widgets/full_nav_bar.dart';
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
  @override
  void initState() {
    super.initState();
    // Full view opens on Today.
    fullTab.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayTab(onBrowse: () => fullTab.value = 1),
      const ReadTab(),
      const FeelingsScreen(),
    ];
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: fullTab,
          builder: (context, tab, _) =>
              IndexedStack(index: tab, children: pages),
        ),
      ),
      bottomNavigationBar: const FullNavBar(),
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
    final verse = library.today(state.now, state.firstLaunch);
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
        // A swipe anywhere on the tab steps the verse (D48), as in Simple.
        child: GestureDetector(
          key: const ValueKey('daily-swipe'),
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          child: Column(
            children: [
              Expanded(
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
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Palette.muted,
                                ),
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
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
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
                    const SizedBox(height: 10),
                    DailyVerse(offset: _offset, slide: _slide, onStep: _go),
                    // Below the verse, so the verse of the day comes first (D48).
                    if (lastVerse != null) ...[
                      const SizedBox(height: 10),
                      _ContinueCard(verse: lastVerse),
                    ],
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
                                      if (onBrowse != null) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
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
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: BigButton(
                  key: const ValueKey('daily-previous'),
                  label: l10n.previousVerse,
                  border: Palette.line,
                  onTap: () => onStep(-1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BigButton(
                  key: const ValueKey('daily-next'),
                  label: l10n.nextVerse,
                  border: Palette.saffron,
                  primary: true,
                  onTap: () => onStep(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<int>(
            valueListenable: offset,
            builder: (context, step, _) {
              final verse = library.today(
                state.now,
                state.firstLaunch,
                offset: step,
              );
              return ListenButton(big: true, group: library.groupOf(verse));
            },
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
        Verse at(int o) =>
            library.today(state.now, state.firstLaunch, offset: step + o);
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
                  builder: (context, child) => Transform.translate(
                    offset: Offset(slide.value, 0),
                    child: child,
                  ),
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
                    stepped ? '${l10n.verseLabel} $id' : l10n.todayBadge(id),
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
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 90),
                  child: VerseTextView(
                    text: shown,
                    compact: true,
                    ownCredit: false,
                  ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
