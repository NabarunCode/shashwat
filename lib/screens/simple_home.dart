import '../widgets/samples_draft.dart';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/first_use_hints.dart';
import '../audio/listen_controller.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/listen_button.dart';
import '../widgets/language_picker.dart';
import '../widgets/picture_card.dart';
import '../widgets/pinch_text_size.dart';
import '../widgets/reading_controls.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/swipe_effect.dart';
import '../widgets/swipe_hint.dart';
import 'full_home.dart';
import 'read_screen.dart';
import 'settings_screen.dart';
import 'verse_screen.dart';

/// Simple mode (design/Simple.dc.html): today's verse, its picture, the
/// meaning in one language, a big Listen, Previous and Next. Nothing else.
///
/// It opens on the verse the person last read (AppState.lastVerseId), in
/// either view, with "Back to today's verse" one tap away.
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
  PageController? _controller;

  /// The verse the pager is built around, and its page index (0 when there
  /// is no previous verse, else 1).
  String? _centreId;
  int _centre = 0;
  bool _moving = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// A fresh controller whenever the verse in the middle changes, so the
  /// pager always rests on the middle page with its neighbours either side.
  PageController _controllerFor(String id, int centre) {
    // id also names the next page, so a pager whose neighbours change
    // (a passage or list scope set or left) gets a fresh controller too.
    if (_controller != null && id == _centreId && centre == _centre) {
      return _controller!;
    }
    final old = _controller;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _centreId = id;
    _centre = centre;
    _moving = false;
    return _controller = PageController(initialPage: centre);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final today = library.today(state.now, state.firstLaunch);
    final last = state.lastVerseId;
    final verse = (last == null ? null : library.byId(last)) ?? today;
    final group = library.groupOf(verse);
    // Inside a passage or list opened from Simple view, Previous and Next
    // walk that list (every verse of a passage, D29); past its end, or once
    // the reader is elsewhere, they follow the reading path again.
    final scope = state.simpleScope;
    final scoped = scope == null || !scope.contains(verse.id)
        ? null
        : groupPages(library, [for (final id in scope) ?library.byId(id)]);
    final at = scoped?.indexWhere((g) => g.any((v) => v.id == verse.id));
    final prev = scoped != null && at! > 0
        ? scoped[at - 1]
        : scoped != null
        ? null
        : library.previousGroup(verse, wisdomOnly: state.wisdomOnly);
    final next = scoped != null && at! < scoped.length - 1
        ? scoped[at + 1]
        : library.nextGroup(
            scoped?.last.last ?? verse,
            wisdomOnly: state.wisdomOnly,
          );
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Short form so the date always fits on one line ("Tue, 8 Dec").
    final date = DateFormat('EEE, d MMM', locale).format(state.now);
    final pages = [?prev, group, ?next];
    final centre = prev == null ? 0 : 1;
    final pagerId = '${group.first.id}-$centre-${next?.first.id}';
    final controller = _controllerFor(pagerId, centre);

    void commitPrev() {
      if (prev == null) return;
      ListenScope.read(context)?.stop();
      state.swipeHintSeen = true;
      state.lastVerseId = prev.first.id;
    }

    void commitNext() {
      if (next == null) return;
      ListenScope.read(context)?.stop();
      state.swipeHintSeen = true;
      for (final v in group) {
        state.markRead(v.id);
      }
      state.lastVerseId = next.first.id;
    }

    // Buttons slide the page the same way a swipe does; the move is saved
    // when the slide lands (see the ScrollEndNotification below).
    void slideTo(int page, VoidCallback commit) {
      if (_moving) return;
      if (reduceMotion(context) || !controller.hasClients) {
        commit();
        return;
      }
      _moving = true;
      controller.animateToPage(
        page,
        duration: swipeDuration,
        curve: swipeCurve,
      );
    }

    void goPrev() => slideTo(centre - 1, commitPrev);
    void goNext() => slideTo(centre + 1, commitNext);

    // Hints (D41) wait 10 s; the swipe hint (D30) always comes first.
    return FirstUseHints(
      place: HintPlace.simpleHome,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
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
                    // Same round buttons as Full view, no captions (8 Dec 2026).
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
              Expanded(
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (n) {
                    // Only the pager itself (depth 0), not the verse scrolling.
                    if (n.depth != 0 || !controller.hasClients) return false;
                    final page = (controller.page ?? centre.toDouble()).round();
                    _moving = false;
                    if (page < centre) commitPrev();
                    if (page > centre) commitNext();
                    return false;
                  },
                  child: SwipeHint(
                    key: ValueKey('simple-hint-${group.first.id}'),
                    controller: controller,
                    hasNext: next != null,
                    // Two fingers change the text size (D41); one swipes.
                    child: PinchTextSize(
                      child: PageView(
                        key: ValueKey('simple-pager-$pagerId'),
                        controller: controller,
                        physics: const VersePagePhysics(),
                        children: [
                          for (final (i, g) in pages.indexed)
                            SwipePageEffect(
                              key: ValueKey('simple-page-${g.first.id}'),
                              controller: controller,
                              index: i,
                              child: _SimpleVersePage(group: g, today: today),
                            ),
                        ],
                      ),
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
                          child: BigButton(
                            label: l10n.previousVerse,
                            border: Palette.line,
                            onTap: prev == null ? null : goPrev,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BigButton(
                            label: l10n.nextVerse,
                            border: Palette.saffron,
                            primary: true,
                            onTap: next == null ? null : goNext,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Sanskrit then the meaning; heard to the end counts as read.
                    ListenButton(big: true, group: group),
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
    final size = state.simpleTextSize;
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

    // The text fades out above the buttons, so it reads as "scroll for more"
    // rather than cut off.
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [0.9, 1],
      ).createShader(rect),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
        children: [
          VerseHeading(
            label: [
              isToday ? l10n.todayLabel : l10n.verseLabel,
              if (state.wisdomOnly) l10n.pathWisdom,
            ].join(' · '),
            number: id,
            size: size,
            favouriteId: group.first.id,
            backToToday: isToday ? null : () => state.lastVerseId = null,
          ),
          const SizedBox(height: 14),
          PictureCard(
            motif: verse.pictureMotif,
            seed: verse.id,
            semanticLabel: l10n.pictureLabel(id),
            borderRadius: BorderRadius.circular(20),
            chapter: verse.chapter,
          ),
          const SizedBox(height: 14),
          if (fallbackNote != null) ...[
            Text(
              fallbackNote,
              style: TextStyle(fontSize: 17, color: Palette.mutedSoft),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            meaning.text ?? l10n.noTranslationYet,
            style: TextStyle(
              fontSize: size + 2,
              height: 1.5,
              color: meaning.isEmpty ? Palette.muted : Palette.textBright,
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
          const SizedBox(height: 24),
        ],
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
    required this.label,
    required this.number,
    required this.size,
    required this.favouriteId,
    this.backToToday,
    this.minNumberRow = 0,
  });
  final String label;

  /// The number row's least height. The Full verse page asks for 48, so its
  /// star stays a full tap target (it was 48 in that page's app bar, D23).
  final double minNumberRow;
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
                      context.l10n.simpleToday,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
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
              if (showDraftSamples) const ShareVerseButtonDraft(),
              FavouriteButton(verseId: favouriteId, size: 30),
            ],
          ),
        ),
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
