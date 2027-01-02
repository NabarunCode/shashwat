import 'dart:async';

import 'package:flutter/gestures.dart' show Drag;
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/models.dart';
import '../data/verse_library.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/bleed.dart';
import 'full_home.dart';
import '../widgets/first_use_hints.dart';
import '../widgets/full_nav_bar.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/listen_button.dart';
import '../widgets/mode_switch.dart';
import '../widgets/picture_card.dart';
import '../widgets/pinch_text_size.dart';
import '../widgets/reading_controls.dart';
import '../widgets/screen_shape.dart';
import '../widgets/side_picture.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/swipe_hint.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/spoken_text.dart';
import '../widgets/verse_frame.dart';
import 'eighteen_days_screen.dart';
import 'settings_screen.dart';
import 'simple_home.dart';

/// Opens [verse] for reading. There are two views only, Simple and Full (D44):
///
/// - In Simple view a picked verse opens in Simple view itself (big text,
///   Previous, Listen, Next), so Simple never shows a second kind of verse
///   page. Lists pushed on top (Chapters, a chapter, Favourites) close.
/// - In Full view it opens the verse screen. Swiping moves through [within]
///   (a passage or chapter), or the whole reading path when it is null.
///   Linked verses (D10) are one page, with their own numbers inside the
///   text (D29).
///
/// [day]: [within] is a day of the Gita in 18 days (D121).
void openVerse(
  BuildContext context,
  Verse verse, {
  List<Verse>? within,
  String? title,
  int? day,
}) {
  final state = AppScope.state(context);
  if (state.mode == AppMode.simple) {
    ListenScope.read(context)?.stop();
    // A passage or list keeps its own order in Simple view too (D29, D46);
    // a chapter (no list) follows the reading path.
    state.setSimpleScope(within?.map((v) => v.id).toList(), day: day);
    // Picked by hand: also when it is the verse "Continue at" offers, which
    // otherwise left today's verse on the screen (D76).
    state.continueFrom = null;
    state.lastVerseId = verse.id;
    Navigator.of(context).popUntil((r) => r.isFirst);
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          VerseScreen(initial: verse, within: within, title: title, day: day),
    ),
  );
}

/// "Arjuna said: ..." at the start of a translation, when the speaker label
/// above already says it. Hindi ("अर्जुन ने कहा: ") and Bengali ("অর্জুন
/// বললেন: ") too: 59 verses showed the speaker twice there (review M1).
final speakerPrefix = RegExp(
  r'^(?:[A-Z][A-Za-z ]{2,30} (?:said|asked|replied)'
  r'|[\u0900-\u097F ]{2,30} ने (?:कहा|पूछा)'
  r'|[\u0980-\u09FF ]{2,30} (?:বললেন|জিজ্ঞেস করলেন)): ',
);

String? speakerLabel(BuildContext context, String? speaker) =>
    switch (speaker) {
      'arjuna' => context.l10n.speakerArjuna,
      'krishna' => context.l10n.speakerKrishna,
      'sanjaya' => context.l10n.speakerSanjaya,
      'dhritarashtra' => context.l10n.speakerDhritarashtra,
      _ => null,
    };

class VerseScreen extends StatefulWidget {
  const VerseScreen({
    super.key,
    required this.initial,
    this.within,
    this.title,
    this.day,
  });

  final Verse initial;
  final List<Verse>? within;
  final String? title;

  /// The day of the Gita in 18 days this list is (D121).
  final int? day;

  @override
  State<VerseScreen> createState() => _VerseScreenState();
}

/// [list] as pages: a linked group (D10) is one page, every other verse its
/// own page, in order.
List<List<Verse>> groupPages(VerseLibrary library, List<Verse> list) {
  final pages = <List<Verse>>[];
  final seen = <String>{};
  for (final v in list) {
    if (seen.contains(v.id)) continue;
    final g = library.groupOf(v);
    seen.addAll(g.map((x) => x.id));
    pages.add(g);
  }
  return pages;
}

class _VerseScreenState extends State<VerseScreen> {
  late List<List<Verse>> _pages;
  late PageController _controller;

  /// A swipe that starts on the pinned controls moves the pages too, as on
  /// Daily verse and Simple (D54): the strip hands its drag to the pager.
  Drag? _stripDrag;
  late int _page;
  bool _ready = false;

  /// "Simple view" (D71): Simple opens on the verse on screen, keeping a
  /// passage or list in its own order, as a pick in Simple does (D44).
  void _toSimple() {
    final state = AppScope.state(context);
    ListenScope.read(context)?.stop();
    state.setSimpleScope(
      widget.within?.map((v) => v.id).toList(),
      day: widget.day,
    );
    state.lastVerseId = _pages[_page].first.id;
    // Like Settings: the new view's home, with nothing left above it.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.state(context);
    _listen = ListenScope.read(context);
    if (_ready) return;
    final library = AppScope.library(context);
    _pages = groupPages(
      library,
      widget.within ??
          library.pathVerses(wisdomOnly: AppScope.state(context).wisdomOnly),
    );
    _page = _pages.indexWhere((g) => g.any((v) => v.id == widget.initial.id));
    if (_page < 0) {
      // A verse off the reading path (a Wisdom path reader opening a
      // full-reading verse) goes in its place by order, so Previous and
      // Next carry on from there instead of jumping to the start.
      final g = library.groupOf(widget.initial);
      final at = _pages.indexWhere((p) => p.first.order > g.first.order);
      _page = at < 0 ? _pages.length : at;
      _pages = [..._pages]..insert(_page, g);
    }
    _controller = PageController(initialPage: _page);
    _ready = true;
    _state!.versePages++;
    // A verse opened over a page Listen still reads (a passage, say) stops
    // it, as every other pick does: a swipe here would move that page's
    // voice (D102). "Listen to this chapter" starts itself and stops it too.
    if (_state!.chapterListenAt == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _listen?.stop();
      });
    }
    _markRead();
  }

  Timer? _readTimer;
  AppState? _state;

  /// Remembers the verse, so the app reopens here. It counts as read after
  /// 8 seconds on it, or when the reader moves on with Next (D23).
  void _markRead() {
    final group = _pages[_page];
    final id = group.first.id;
    // After this frame, so marking progress never rebuilds during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppScope.state(context);
      // Quiet: the home tabs underneath learn it when this screen closes.
      state.quietly(() => state.lastVerseId = id);
    });
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) _markGroupRead(group);
    });
  }

  void _markGroupRead(List<Verse> group) {
    final state = AppScope.state(context);
    state.quietly(() {
      for (final v in group) {
        state.markRead(v.id);
      }
    });
    // The last verse of a day of the 18 days: "Day 4 done" shows now.
    if (widget.day != null && group == _pages.last) state.flush();
  }

  ListenController? _listen;

  @override
  void dispose() {
    _readTimer?.cancel();
    // Tell the screens underneath about the verses read here.
    final state = _state;
    if (state != null) {
      state.versePages--;
      WidgetsBinding.instance.addPostFrameCallback((_) => state.flush());
      WidgetsBinding.instance.scheduleFrame();
    }
    _listen?.stop();
    _controller.dispose();
    super.dispose();
  }

  // Lets a quick second flick carry on past the page still settling.
  final _chain = SwipeChain();

  /// Built pages, reused while the language and view stay the same, as in
  /// Simple: the page counter changing halfway through a slide then
  /// rebuilds the header and buttons only, not the two verses in flight
  /// (about 900 widgets in one frame before, 19 Dec 2026). Each page still
  /// follows the settings it reads.
  final Map<int, Widget> _pageWidgets = {};
  Object? _pageWidgetsFor;

  // Buttons go on from where the pager is heading, so taps chain too.
  void _go(int delta) {
    if (!_controller.hasClients) return;
    final to = _chain
        .stepFrom(_controller, delta, _page)
        .clamp(0, _pages.length - 1);
    _chain.lastTarget = to;
    reduceMotion(context)
        ? _controller.jumpToPage(to)
        : _controller.animateToPage(
            to,
            duration: swipeDuration,
            curve: swipeCurve,
          );
  }

  /// Previous and Next on the phone's player (D92).
  List<Verse>? _turn(List<Verse> from, int by, {bool look = false}) {
    final to = _pages.indexWhere((g) => g.first.id == from.first.id) + by;
    if (!mounted || !_controller.hasClients) return null;
    if (to < 0 || to >= _pages.length) return null;
    if (!look) _chain.turnTo(context, _controller, to);
    return _pages[to];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final group = _pages[_page];
    final full = AppScope.state(context).mode == AppMode.full;
    final pagesFor = (AppScope.language(context), full);
    if (pagesFor != _pageWidgetsFor) {
      _pageWidgets.clear();
      _pageWidgetsFor = pagesFor;
    }
    // The page's own context: beside the picture its margins are its half's.
    Widget controls(BuildContext context) => GestureDetector(
      key: const ValueKey('verse-controls-swipe'),
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (d) =>
          _stripDrag = _controller.position.drag(d, () => _stripDrag = null),
      onHorizontalDragUpdate: (d) => _stripDrag?.update(d),
      onHorizontalDragEnd: (d) => _stripDrag?.end(d),
      onHorizontalDragCancel: () => _stripDrag?.cancel(),
      child: SafeArea(
        // The same divider over the controls as Simple view (D56).
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Divider(height: 1, thickness: 1, color: Palette.line),
            Padding(
              padding: EdgeInsets.fromLTRB(
                VerseFrame.sideOf(context),
                VerseFrame.controlsTop,
                VerseFrame.sideOf(context),
                // The link's own 48 dp give the room below (D73).
                full && !VerseFrame.linkAtEnd(context)
                    ? 0
                    : VerseFrame.controlsBottom,
              ),
              // Previous, Listen, Next in one row (D73); the view link
              // under it slides away while reading down.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VerseControls(
                    onPrev: _page > 0 ? () => _go(-1) : null,
                    onNext: _page < _pages.length - 1 ? () => _go(1) : null,
                    listen: ListenButton(
                      big: true,
                      group: group,
                      turn: _turn,
                      // A list (Feelings, favourites, a passage) plays to
                      // its end; a chapter stops where it ends (D93).
                      playOn: PlayOn(
                        chapterStops: widget.within == null,
                        ownList: widget.day != null,
                      ),
                    ),
                  ),
                  // The view link under Listen (D71, D73); at big text or
                  // on a short phone it ends the page instead (D68).
                  if (full && !VerseFrame.linkAtEnd(context))
                    ViewLink(
                      key: const ValueKey('verse-to-simple'),
                      toSimple: true,
                      before: _toSimple,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return AutoHideLinks(
      child: BleedBackdrop(
        child: SpreadFrame(
          bar: full ? const FullSideBar(closesRoute: true) : null,
          picture: SidePicture(
            controller: _controller,
            chain: _chain,
            verseId: group.first.id,
            label: context.verseLabel(group),
            onPrev: _page > 0 ? () => _go(-1) : null,
            onNext: _page < _pages.length - 1 ? () => _go(1) : null,
          ),
          child: Builder(
            builder: (context) => Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                // See-through: the picture runs behind the header (D63).
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                // The verse number on top (it changes as you swipe), the chapter or
                // passage under it, small.
                titleSpacing: 0,
                // The same header as the home screens: the list it came from, then
                // Language, A+ and Settings (D44, D46). The verse number and star
                // sit in the page, as in Simple view.
                // Each part sits 14 px down, so the buttons line up with the home
                // header's to the pixel (D56).
                leading: const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: BackButton(),
                ),
                // The app name, as on the home screens (D73); the chapter or list
                // name moved down to the verse heading, where it has room.
                // Centred on Back and the round buttons, 14 px down like them.
                // With no date under it, it would float above them if it sat
                // where the home header's name sits.
                title: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.appName,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: VerseFrame.titleSize,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: Palette.saffron,
                      ),
                    ),
                  ),
                ),
                toolbarHeight: 70,
                actions: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      8,
                      14,
                      VerseFrame.sideOf(context),
                      0,
                    ),
                    child: Row(
                      children: [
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
                  ),
                ],
              ),
              // Text size hint after 30 s on one verse (D41); pinch to resize.
              body: FirstUseHints(
                place: HintPlace.verse,
                pageKey: _page,
                child: SwipeHint(
                  controller: _controller,
                  hasNext: _page < _pages.length - 1,
                  child: VerseSteps(
                    onPrev: _page > 0 ? () => _go(-1) : null,
                    onNext: _page < _pages.length - 1 ? () => _go(1) : null,
                    child: PinchTextSize(
                      child: _chain.listen(
                        child: PageView.builder(
                          controller: _controller,
                          // Our physics snaps (PageView's would lose a quick second
                          // flick by rounding from where the page is in flight).
                          pageSnapping: false,
                          physics: VersePagePhysics(chain: _chain),
                          itemCount: _pages.length,
                          onPageChanged: (i) {
                            // Moving forward counts the verses just left as read.
                            if (i > _page) _markGroupRead(_pages[_page]);
                            AppScope.state(context).swipeHintSeen = true;
                            // Listen belongs to its page: a new page stops it.
                            ListenScope.read(context)?.leave(_pages[i]);
                            setState(() => _page = i);
                            _markRead();
                          },
                          itemBuilder: (context, i) => _pageWidgets.putIfAbsent(
                            i,
                            () => SwipePageEffect(
                              controller: _controller,
                              index: i,
                              child: _VersePage(
                                group: _pages[i],
                                // A list's own name (passage, feeling, Favourites),
                                // else the chapter of this verse (D73).
                                place:
                                    widget.title ??
                                    AppScope.library(context)
                                        .chapter(_pages[i].first.chapter)
                                        ?.displayName(
                                          AppScope.language(context),
                                        ) ??
                                    l10n.chapterTitle(
                                      context.digits(_pages[i].first.chapter),
                                    ),
                                inList: widget.within != null,
                                dayDone: i == _pages.length - 1
                                    ? widget.day
                                    : null,
                                toSimple: full ? _toSimple : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // The same controls as Simple view: big Previous and Next, Listen.
              // Full view keeps its own bar under them (D52), so every Full screen
              // has Today, Read and Feelings one tap away.
              // On a tablet held sideways the bar is at the side (D109).
              bottomNavigationBar:
                  full && ScreenShape.of(context) != ScreenShape.sideways
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MediaQuery.removePadding(
                          context: context,
                          removeBottom: true,
                          child: controls(context),
                        ),
                        const HidingNavBar(
                          child: FullNavBar(closesRoute: true),
                        ),
                      ],
                    )
                  : controls(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersePage extends StatelessWidget {
  const _VersePage({
    required this.group,
    required this.place,
    this.inList = false,
    this.dayDone,
    this.toSimple,
  });
  final List<Verse> group;

  /// Shown above the verse number, in full width (D73).
  final String place;

  /// Set in Full view: the view link at the end of the page at big text
  /// (D68, D71) switches to Simple on this verse.
  final VoidCallback? toSimple;

  /// On the last page of a day of the 18 days: that day (D121).
  final int? dayDone;

  /// Opened inside a passage or list: no link to a passage then (D55).
  final bool inList;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final mode = modeIn(state.translationMode, lang);
    final verse = group.first;
    final id = context.verseLabel(group);
    final useBengali = lang == ContentLanguage.bn && verse.bengali != null;
    final scripts = group
        .map((v) => useBengali ? v.bengali : v.devanagari)
        .whereType<String>();
    final script = scripts.isEmpty ? null : scripts.join('\n');
    final romans = group.map((v) => v.iast).whereType<String>();
    final roman = romans.isEmpty ? null : romans.join('\n');
    final words = [for (final v in group) ...v.words];
    final speaker = speakerLabel(context, verse.speaker);
    final scale = state.textScale;
    // Small labels and the roman line grow with A+ up to 1.3x, so long
    // roman words never break mid-word (D80, review M10).
    final smallScale = scale < 1.3 ? scale : 1.3;

    // Simple's frame (D56): margins, gaps, picture corners, text sizes and
    // the fade while there is more below.
    return PagePicture(
      verseId: verse.id,
      child: ScrollFade(
        builder: (controller) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            VerseFrame.sideOf(context),
            VerseFrame.gap,
            VerseFrame.sideOf(context),
            24,
          ),
          children: [
            ...verseTop(
              context,
              heading: VerseHeading(
                label: place,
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
            // No "Read together" line: the heading shows the range (D73).
            if (speaker != null && verse.speakerLine != null) ...[
              Text(
                speaker,
                style: TextStyle(
                  // Grows with A+ up to 1.3x (D80, review M10).
                  fontSize: 14 * smallScale,
                  fontWeight: FontWeight.w600,
                  color: Palette.saffron,
                ),
              ),
              const SizedBox(height: 6),
            ],
            // The meaning first, as in Simple view; the switch under it (D55).
            if (group.length == 1)
              VerseTextView(
                text: textFor(verse, mode, lang),
                dropSpeaker: speaker != null && verse.speakerLine != null,
                plains: plainsOf(group, lang),
                lang: lang,
              )
            else
              GroupTextView(
                parts: [
                  for (final v in group)
                    (
                      id: v.id,
                      label: context.digits(v.id),
                      text: textFor(v, mode, lang),
                    ),
                ],
                dropSpeaker: speaker != null && verse.speakerLine != null,
                plains: plainsOf(group, lang),
                lang: lang,
              ),
            if (dayDone != null) DayDoneLink(day: dayDone!),
            const SizedBox(height: 14),
            TranslationModeSwitch(
              value: mode,
              onChanged: (m) => state.translationMode = m,
            ),
            if (script != null) ...[
              const SizedBox(height: 16),
              SanskritBlock(
                script,
                selectable: true,
                style: TextStyle(
                  fontFamily: useBengali ? bodyFontFor(lang) : titleFont,
                  fontSize: VerseFrame.sanskritOf(context),
                  height: VerseFrame.sanskritHeight,
                  color: Palette.sanskrit,
                ),
              ),
            ],
            if (state.showRoman &&
                mode != TranslationMode.sanskrit &&
                roman != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                roman,
                key: const ValueKey('roman-line'),
                style: TextStyle(
                  fontSize: 15 * smallScale,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                  color: Palette.muted,
                ),
              ),
            ],
            // The same link and words as Simple view (D55), shown where Simple
            // shows it, and not inside a passage already.
            if (!inList &&
                verse.hasPassage &&
                !group.any((v) => v.id == verse.passageStart)) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('verse-passage'),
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
            if (mode != TranslationMode.word && words.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                l10n.wordMeanings,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Palette.saffron,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final w in words)
                    _WordChip(
                      scale: scale,
                      sa: w.sa,
                      meaning: w.meaning[lang.name] ?? w.meaning['en'] ?? '',
                    ),
                ],
              ),
            ],
            if (toSimple != null && VerseFrame.linkAtEnd(context)) ...[
              const SizedBox(height: 8),
              ViewLink(
                key: const ValueKey('verse-to-simple'),
                toSimple: true,
                before: toSimple,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.sa, required this.meaning, this.scale = 1});
  final String sa, meaning;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Palette.surface,
      border: Border.all(color: Palette.line),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text.rich(
      style: TextStyle(fontSize: 15 * scale),
      TextSpan(
        children: [
          TextSpan(
            text: sa,
            style: TextStyle(fontStyle: FontStyle.italic, color: Palette.teal),
          ),
          if (meaning.isNotEmpty) TextSpan(text: '  $meaning'),
        ],
      ),
    ),
  );
}

/// The text for the chosen translation mode, with a short note when it is
/// missing or shown from a fallback.
class VerseTextView extends StatelessWidget {
  const VerseTextView({
    super.key,
    required this.text,
    this.dropSpeaker = false,
    this.ownCredit = false,
    this.plains,
    this.lang,
  });

  /// The verses' Plain meanings and the language shown, so the word being
  /// read lights up while Listen plays (D82); null leaves the text still.
  final Map<String, String>? plains;
  final ContentLanguage? lang;

  final VerseText text;

  /// Leave out "Arjuna said: " when the speaker label above shows it.
  final bool dropSpeaker;

  /// False everywhere since D73: no "Translation: Shashwat translation"
  /// line (credits are in Settings). Other sources (the 1922 one) keep
  /// their licence credit.
  final bool ownCredit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // One reading size on every verse screen (D56).
    final size = VerseFrame.meaningOf(context);
    if (text.isEmpty) {
      return Text(
        text.isWords ? l10n.wordsNotReady : l10n.noTranslationYet,
        style: TextStyle(fontSize: size - 2, color: Palette.muted),
      );
    }
    final note = switch (text.fallbackFrom) {
      null => null,
      'en' => l10n.fallbackEnglish,
      _ => l10n.fallbackMode,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The fallback note above the text, as in Simple view (D56).
        if (note != null) ...[
          Text(
            note,
            style: TextStyle(
              fontSize: VerseFrame.noteSize,
              color: Palette.mutedSoft,
            ),
          ),
          const SizedBox(height: 6),
        ],
        SpokenText(
          pieces: [
            SpokenPiece(
              dropSpeaker
                  ? text.text!.replaceFirst(speakerPrefix, '')
                  : text.text!,
              plains: plains,
            ),
          ],
          lang: (lang ?? ContentLanguage.en).name,
          style: TextStyle(
            fontSize: size,
            height: VerseFrame.meaningHeight,
            color: Palette.textBright,
            fontStyle: text.isRoman ? FontStyle.italic : FontStyle.normal,
          ),
        ),
        TranslationCredit(
          text: text,
          ownCredit: ownCredit,
          fontSize: VerseFrame.noteSize,
        ),
      ],
    );
  }
}

/// A linked group's text in one passage, each verse's own number small and
/// teal before its words, so the verses read as one but can still be cited
/// (D10, D29).
class GroupTextView extends StatelessWidget {
  const GroupTextView({
    super.key,
    required this.parts,
    this.dropSpeaker = false,
    this.plains,
    this.lang,
  });

  /// As on [VerseTextView] (D82).
  final Map<String, String>? plains;
  final ContentLanguage? lang;

  final List<({String id, String label, VerseText text})> parts;

  /// Leave out "Arjuna said: " at the start when the label above shows it.
  final bool dropSpeaker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = VerseFrame.meaningOf(context);
    final present = parts.where((p) => !p.text.isEmpty).toList();
    if (present.isEmpty) return VerseTextView(text: parts.first.text);
    final fallback = present
        .map((p) => p.text.fallbackFrom)
        .firstWhere((f) => f != null, orElse: () => null);
    final note = switch (fallback) {
      null => null,
      'en' => l10n.fallbackEnglish,
      _ => l10n.fallbackMode,
    };
    final numberStyle = TextStyle(
      fontSize: size * 0.68,
      fontWeight: FontWeight.w700,
      fontStyle: FontStyle.normal,
      color: Palette.teal,
    );
    // While Listen reads this group, the verse being read is marked (D31).
    final listen = ListenScope.of(context);
    final reading = listen != null && listen.status == ListenStatus.playing
        ? listen.currentVerseId
        : null;
    final readingStyle = TextStyle(
      backgroundColor: Palette.teal.withValues(alpha: 0.14),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (note != null) ...[
          Text(
            note,
            style: TextStyle(
              fontSize: VerseFrame.noteSize,
              color: Palette.mutedSoft,
            ),
          ),
          const SizedBox(height: 6),
        ],
        SpokenText(
          key: const ValueKey('group-text'),
          lang: (lang ?? ContentLanguage.en).name,
          style: TextStyle(
            fontSize: size,
            height: VerseFrame.meaningHeight,
            color: Palette.textBright,
            fontStyle: present.first.text.isRoman
                ? FontStyle.italic
                : FontStyle.normal,
          ),
          pieces: [
            for (final (i, p) in present.indexed) ...[
              SpokenPiece(
                '${i == 0 ? '' : ' '}${p.label}\u00A0',
                style: numberStyle,
              ),
              SpokenPiece(
                i == 0 && dropSpeaker
                    ? p.text.text!.replaceFirst(speakerPrefix, '')
                    : p.text.text!,
                style: p.id == reading ? readingStyle : null,
                plains: plains == null || plains![p.id] == null
                    ? null
                    : {p.id: plains![p.id]!},
              ),
            ],
          ],
        ),
        TranslationCredit(
          text: present.first.text,
          fontSize: VerseFrame.noteSize,
        ),
      ],
    );
  }
}

/// "Translation: Annie Besant, 1922" under a translation that names its source.
class TranslationCredit extends StatelessWidget {
  const TranslationCredit({
    super.key,
    required this.text,
    this.fontSize = 14,
    this.ownCredit = false,
  });

  final VerseText text;
  final double fontSize;
  final bool ownCredit;

  @override
  Widget build(BuildContext context) {
    final source = AppScope.library(context).source(text.sourceId);
    if (source == null || text.isEmpty) return const SizedBox.shrink();
    if (!ownCredit && source.id.endsWith('-shashwat')) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        context.l10n.translationCredit(source.shortCredit),
        style: TextStyle(fontSize: fontSize, color: Palette.muted),
      ),
    );
  }
}
