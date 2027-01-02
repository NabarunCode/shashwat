import '../audio/listen_controller.dart';

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:material_ui/material_ui.dart';

import '../data/chapter_notes.dart';
import '../data/models.dart';
import '../data/verse_text.dart';
import '../search/verse_search.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/choice_row.dart';
import '../widgets/full_nav_bar.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/screen_shape.dart';
import '../widgets/verse_frame.dart';
import 'eighteen_days_screen.dart';
import 'full_home.dart';
import 'verse_screen.dart';

/// What the right pane of Chapters shows on a tablet held sideways (D109):
/// a chapter's number, 0 for Favourites, or null for the chapter the reader
/// is in.
final openPane = ValueNotifier<int?>(null);

/// Read tab: the 18 chapters, then the verses of one chapter. On a tablet
/// held sideways both at once: chapters on the left, verses on the right.
class ReadTab extends StatefulWidget {
  const ReadTab({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  State<ReadTab> createState() => _ReadTabState();
}

class _ReadTabState extends State<ReadTab> {
  late final _query = TextEditingController(text: widget.initialQuery);

  /// Results for [_query], worked out once per key press, not per build.
  List<Verse> _results = const [];
  String _ran = '';
  ContentLanguage? _ranLang;

  List<Verse> _resultsFor(ContentLanguage lang) {
    if (_query.text != _ran || lang != _ranLang) {
      _ran = _query.text;
      _ranLang = lang;
      _results = VerseSearch.of(AppScope.library(context)).run(_ran, lang);
    }
    return _results;
  }

  @override
  void initState() {
    super.initState();
    openPane.value = null;
    openPane.addListener(_reveal);
  }

  /// The chapter picked from the wheel may be far down the list.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final row = _openRow.currentContext;
    if (!mounted || row == null) return;
    final box = row.findRenderObject()!;
    final position = Scrollable.of(row).position;
    for (final p in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      position.ensureVisible(box, alignmentPolicy: p);
    }
  });

  final _openRow = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Build the search index in the background as the page opens (D86).
    VerseSearch.of(AppScope.library(context))
        .warmInBackground(AppScope.language(context));
  }

  @override
  void dispose() {
    openPane.removeListener(_reveal);
    _query.dispose();
    super.dispose();
  }

  /// Keeps the chapters, their scroll and the search when the tablet turns.
  final _chapters = GlobalKey();

  @override
  Widget build(BuildContext context) {
    if (ScreenShape.of(context) != ScreenShape.sideways) {
      return KeyedSubtree(key: _chapters, child: _list(context, null));
    }
    return ValueListenableBuilder<int?>(
      valueListenable: openPane,
      builder: (context, picked, _) {
        final library = AppScope.library(context);
        final last = AppScope.state(context).lastVerseId;
        final open =
            picked ?? (last == null ? null : library.byId(last))?.chapter ?? 1;
        final chapter = library.chapter(open);
        return TwoPanes(
          left: KeyedSubtree(key: _chapters, child: _list(context, open)),
          right: open == 0 || chapter == null
              ? _Favourites(
                  key: const ValueKey('pane-favourites'),
                  title: PaneTitle(context.l10n.favourites),
                )
              : _ChapterVerses(
                  // A new chapter starts at its top.
                  key: ValueKey('pane-$open'),
                  chapter: chapter,
                  title: PaneTitle(
                    chapter.displayName(AppScope.language(context)),
                  ),
                ),
        );
      },
    );
  }

  /// The chapters. [open] is the one shown beside them (D109); null when a
  /// tap opens the chapter's own page.
  Widget _list(BuildContext context, int? open) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final state = AppScope.state(context);
    final wisdomOnly = state.wisdomOnly;
    final lastId = state.lastVerseId;
    final continueAt = state.mode == AppMode.full && lastId != null
        ? library.byId(lastId)
        : null;
    // One title in both views, the same size, colour and place (D65):
    // Simple's Chapters page keeps only Back in its bar.
    final searching = _query.text.trim().isNotEmpty;
    final results = searching ? _resultsFor(lang) : const <Verse>[];
    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      // Beside a chapter all 18 rows are kept, so the open one can be
      // brought into view.
      scrollCacheExtent: open == null
          ? null
          : const ScrollCacheExtent.pixels(3000),
      padding: EdgeInsets.symmetric(
        vertical: 8,
        horizontal: open == null ? pageSide(context, phone: 0) : 0,
      ),
      itemCount: (searching ? results.length : library.chapters.length) + 1,
      separatorBuilder: (_, i) => i == 0 || (open != null && !searching)
          ? const SizedBox.shrink()
          : const Divider(indent: 72),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.chaptersButton,
                  style: TextStyle(
                    // Gotu has no Bengali letters.
                    fontFamily: lang == ContentLanguage.bn
                        ? bodyFontFor(lang)
                        : titleFont,
                    fontSize: 24,
                    color: Palette.saffron,
                  ),
                ),
                const SizedBox(height: 10),
                SearchField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                ),
                if (searching) ...[
                  const SizedBox(height: 14),
                  Text(switch (results.length) {
                    0 => l10n.searchNone,
                    1 => l10n.searchOneVerse,
                    final n => l10n.chapterVerses(context.digits(n)),
                  }, style: TextStyle(color: Palette.muted, fontSize: 15)),
                ],
                // The Gita in 18 days starts and carries on here (D121).
                if (!searching) ...[
                  const SizedBox(height: 10),
                  const DaysCard(),
                ],
                // Full view: pick up where you left off, with the verse
                // number (D68). Simple reopens there anyway.
                if (!searching && continueAt != null) ...[
                  const SizedBox(height: 10),
                  ContinueCard(verse: continueAt),
                ],
                if (!searching) ...[
                  const SizedBox(height: 10),
                  // Both views (D45); the one-line explanation is in Settings.
                  const ReadingPathSwitch(showHint: false),
                  const SizedBox(height: 10),
                  Card(
                    margin: EdgeInsets.zero,
                    shape: open == 0 ? openShape() : null,
                    child: ListTile(
                      leading: Icon(Icons.star_rounded, color: Palette.saffron),
                      title: Text(
                        l10n.favourites,
                        style: const TextStyle(fontSize: 17),
                      ),
                      trailing: Text(
                        context.digits(
                          AppScope.state(context).favourites.length,
                        ),
                        style: TextStyle(color: Palette.muted, fontSize: 15),
                      ),
                      onTap: open != null
                          ? () => openPane.value = 0
                          : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FavouritesScreen(),
                              ),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        if (searching) {
          final v = results[i - 1];
          return SearchResultTile(
            verse: v,
            query: _query.text,
            // Like a chapter list: the verse opens in the view the reader
            // is in, and Next carries on along the reading path (D46).
            onTap: () => openVerse(context, v),
          );
        }
        final c = library.chapters[i - 1];
        final row = ListTile(
          key: ValueKey('chapter-${c.number}'),
          leading: CircleAvatar(
            backgroundColor: Palette.surface,
            foregroundColor: Palette.saffron,
            child: Text(context.digits(c.number)),
          ),
          title: Text(
            c.displayName(lang),
            style: const TextStyle(fontSize: 18),
          ),
          // Two lines only (D45): the name and the verse count. The chapter
          // summary is at the top of the chapter's own page.
          subtitle: Text(
            [
              wisdomOnly
                  ? l10n.chapterVersesOf(
                      context.digits(
                        c.wisdomCount ??
                            library
                                .inChapter(c.number, wisdomOnly: true)
                                .length,
                      ),
                      context.digits(c.verseCount),
                    )
                  : l10n.chapterVerses(context.digits(c.verseCount)),
            ].join(' · '),
            style: TextStyle(color: Palette.muted, height: 1.35, fontSize: 15),
          ),
          minVerticalPadding: 12,
          onTap: open != null
              ? () => openPane.value = c.number
              : () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ChapterScreen(chapter: c)),
                ),
        );
        if (open == null) return row;
        final shown = open == c.number;
        return Padding(
          key: shown ? _openRow : null,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Semantics(
            selected: shown,
            child: Material(
              color: shown ? Palette.surface : Colors.transparent,
              shape: shown ? openShape() : null,
              child: row,
            ),
          ),
        );
      },
    );
  }
}

class ChapterScreen extends StatelessWidget {
  const ChapterScreen({super.key, required this.chapter});
  final Chapter chapter;

  @override
  Widget build(BuildContext context) => _ListPage(
    title: chapter.displayName(AppScope.language(context)),
    body: _ChapterVerses(chapter: chapter),
  );
}

/// A list on a page of its own, under its title. Full view keeps its bar on
/// every reading screen (D52), at the side on a tablet held sideways (D109).
class _ListPage extends StatelessWidget {
  const _ListPage({required this.title, required this.body});
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final full = AppScope.state(context).mode == AppMode.full;
    final sideways = ScreenShape.of(context) == ScreenShape.sideways;
    final page = Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: full && !sideways
          ? const HidingNavBar(child: FullNavBar(closesRoute: true))
          : null,
      body: body,
    );
    return AutoHideLinks(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full && sideways) const FullSideBar(closesRoute: true),
          Expanded(key: const ValueKey('list-page'), child: page),
        ],
      ),
    );
  }
}

/// A chapter's verses, headed by its summary and "Listen to this chapter".
class _ChapterVerses extends StatelessWidget {
  const _ChapterVerses({super.key, required this.chapter, this.title});
  final Chapter chapter;

  /// Its name above the summary, where no page bar shows it (D109).
  final Widget? title;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final verses = library.inChapter(
      chapter.number,
      wisdomOnly: AppScope.state(context).wisdomOnly,
    );
    if (verses.isEmpty) return _EmptyList(l10n.chapterNotBundled);
    // One row per linked group (D10, D29).
    final rows = groupPages(library, verses).map((g) => g.first).toList();
    final read = AppScope.state(context).readVerses;
    return ListView.separated(
      primary: title == null ? null : false,
      padding: EdgeInsets.symmetric(
        horizontal: title == null ? pageSide(context, phone: 0) : 24,
      ),
      itemCount: rows.length + 1,
      separatorBuilder: (_, i) =>
          i == 0 ? const SizedBox.shrink() : const Divider(),
      itemBuilder: (context, j) {
        // The chapter summary and verse count head the list (D45).
        if (j == 0) {
          final note = chapterNote(chapter.number, lang);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?title,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Text(
                  [
                    ?note,
                    // On the Wisdom path, "69 of 72 verses", as the
                    // chapter list says (D80, review M11).
                    verses.length < chapter.verseCount
                        ? l10n.chapterVersesOf(
                            context.digits(verses.length),
                            context.digits(chapter.verseCount),
                          )
                        : l10n.chapterVerses(
                            context.digits(chapter.verseCount),
                          ),
                  ].join('\n'),
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: Palette.muted,
                  ),
                ),
              ),
              // Plays the chapter verse after verse (D93).
              _ListenToChapter(verses: verses),
            ],
          );
        }
        final i = j - 1;
        return VerseListTile(
          verse: rows[i],
          read: read.contains(rows[i].id),
          // Next runs on into the next chapter, as in Simple view (D46);
          // the header names the chapter of the verse on screen.
          onTap: () => openVerse(context, rows[i]),
        );
      },
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Palette.muted, fontSize: 16),
      ),
    ),
  );
}

/// One verse in a list: its number, the meaning in the chosen language
/// (two lines), and the first line of the Sanskrit under it, small. The
/// meaning comes first, as on the verse screen (D18).
/// Search box at the top of Chapters, the same in both views (draft).
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.controller, this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.language(context);
    final hint = context.l10n.searchHint;
    return TextField(
      key: const ValueKey('verse-search'),
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: TextStyle(
        fontSize: 17,
        color: Palette.text,
        fontFamily: bodyFontFor(lang),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Palette.muted, fontSize: 17),
        prefixIcon: Icon(Icons.search, color: Palette.teal, size: 24),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.clearSearch,
                icon: Icon(Icons.close, color: Palette.muted),
                onPressed: () {
                  controller.clear();
                  onChanged?.call('');
                },
              ),
        filled: true,
        fillColor: Palette.surface,
        constraints: const BoxConstraints(minHeight: 56),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: Palette.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: Palette.teal, width: 2),
        ),
      ),
    );
  }
}

/// One search hit: verse number, then the meaning around the match with
/// the matched words tinted saffron (the same tint as Listen, D82).
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({
    super.key,
    required this.verse,
    required this.query,
    required this.onTap,
  });
  final Verse verse;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.language(context);
    final library = AppScope.library(context);
    final group = library.groupOf(verse);
    final meaning = textForGroup(group, TranslationMode.plain, lang).text ?? '';
    final q = VerseSearch.fold(query.trim());
    final found = VerseSearch.wordStart(VerseSearch.fold(meaning), q);
    // Folding keeps the length of ordinary text; if it ever did not, show
    // the meaning without the tint rather than tint the wrong letters.
    final at = found + q.length > meaning.length ? -1 : found;
    final len = q.length;
    var start = 0;
    if (at > 50) {
      start = meaning.lastIndexOf(' ', at - 30);
      start = start < 0 ? 0 : start + 1;
    }
    final shown = (start > 0 ? '… ' : '') + meaning.substring(start);
    final off = start > 0 ? 2 - start : 0;
    final base = TextStyle(
      fontSize: 16,
      height: 1.4,
      color: Palette.text,
      fontFamily: bodyFontFor(lang),
    );
    final spans = <TextSpan>[];
    if (at >= 0) {
      final a = at + off, b = at + off + len;
      spans
        ..add(TextSpan(text: shown.substring(0, a)))
        ..add(
          TextSpan(
            text: shown.substring(a, b),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Palette.text,
              backgroundColor: Palette.saffron.withValues(alpha: 0.28),
            ),
          ),
        )
        ..add(TextSpan(text: shown.substring(b)));
    } else {
      spans.add(TextSpan(text: shown));
    }
    final chapter = library.chapter(verse.chapter)?.displayName(lang) ?? '';
    return ListTile(
      onTap: onTap,
      minVerticalPadding: 10,
      titleAlignment: ListTileTitleAlignment.top,
      leading: VerseNumber(group: group, color: Palette.teal, range: false),
      title: Text.rich(
        TextSpan(style: base, children: spans),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          chapter,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: Palette.muted),
        ),
      ),
    );
  }
}

/// The verse number at the start of a row in a list, always on one line
/// (D114). The column is 52 wide at normal text and grows with the phone's
/// text size up to [_widest]; past that the number stops growing, so the
/// meaning keeps its room. In a fixed 52 the Bengali 18.66 broke in two one
/// step above normal text.
class VerseNumber extends StatelessWidget {
  const VerseNumber({
    super.key,
    required this.group,
    required this.color,
    this.range = true,
  });

  final List<Verse> group;
  final Color color;

  /// Whether a linked group shows its range: "1.26" over "to 1.30".
  final bool range;

  static const _widest = 84.0;

  @override
  Widget build(BuildContext context) {
    // Measured on the number itself: newer phones enlarge small text more
    // than big text.
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _widest / 52);
    final width = (52 * scaler.scale(15) / 15).clamp(52.0, _widest);
    Widget line(String text, TextStyle style) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textScaler: scaler,
        style: style,
      ),
    );
    // A list row allows its first column less height than the row itself
    // has, so two lines of large text may reach past that limit.
    return SizedBox(
      width: width,
      child: OverflowBox(
        fit: OverflowBoxFit.deferToChild,
        maxHeight: double.infinity,
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(
              context.digits(group.first.id),
              TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: color,
              ),
            ),
            if (range && group.length > 1)
              line(
                context.l10n.verseRangeEnd(context.digits(group.last.id)),
                TextStyle(fontSize: 13, color: color),
              ),
          ],
        ),
      ),
    );
  }
}

class VerseListTile extends StatelessWidget {
  const VerseListTile({
    super.key,
    required this.verse,
    required this.onTap,
    this.read = false,
    this.showStar = true,
  });

  final Verse verse;
  final VoidCallback onTap;
  final bool read;

  /// Off in Favourites, where every row is starred: a star there looked
  /// like a button that unstars (D55).
  final bool showStar;

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.language(context);
    final library = AppScope.library(context);
    final group = library.groupOf(verse);
    final meaning = textForGroup(group, TranslationMode.plain, lang).text;
    final sanskrit = (verse.sanskritFor(lang) ?? verse.iast ?? '')
        .split('\n')
        .first;
    final fav = group.any((v) => AppScope.state(context).isFavourite(v.id));
    return ListTile(
      onTap: onTap,
      leading: VerseNumber(
        group: group,
        color: read ? Palette.saffron : Palette.teal,
      ),
      title: Text(
        meaning ?? sanskrit,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: ScreenShape.of(context).tablet ? 18 : 16,
          height: 1.35,
          color: Palette.text,
        ),
      ),
      subtitle: meaning == null || sanskrit.isEmpty
          ? null
          : Text(
              sanskrit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontFamily: lang == ContentLanguage.bn
                    ? bodyFontFor(lang)
                    : titleFont,
                color: Palette.muted,
              ),
            ),
      trailing: fav && showStar
          ? Icon(Icons.star_rounded, size: 20, color: Palette.saffron)
          : null,
    );
  }
}

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _ListPage(title: context.l10n.favourites, body: const _Favourites());
}

/// The verses the person starred, in book order.
class _Favourites extends StatelessWidget {
  const _Favourites({super.key, this.title});

  /// As on [_ChapterVerses].
  final Widget? title;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final ids = state.favourites.toSet();
    // A starred verse inside a linked group shows as that group, once.
    final verses = groupPages(
      library,
      library.verses.where((v) => ids.contains(v.id)).toList(),
    ).map((g) => g.first).toList();
    if (verses.isEmpty) return _EmptyList(l10n.favouritesEmpty);
    final head = title == null ? 0 : 1;
    return ListView.separated(
      primary: title == null ? null : false,
      padding: EdgeInsets.symmetric(
        horizontal: title == null ? pageSide(context, phone: 0) : 24,
      ),
      itemCount: verses.length + head,
      separatorBuilder: (_, i) =>
          i < head ? const SizedBox.shrink() : const Divider(),
      itemBuilder: (context, i) => i < head
          ? title!
          : VerseListTile(
              verse: verses[i - head],
              showStar: false,
              read: state.readVerses.contains(verses[i - head].id),
              onTap: () => openVerse(
                context,
                verses[i - head],
                within: verses,
                title: l10n.favourites,
              ),
            ),
    );
  }
}

/// Full reading or Wisdom path, with a one-line explanation of the choice.
class ReadingPathSwitch extends StatelessWidget {
  const ReadingPathSwitch({super.key, this.showHint = true});

  /// The one-line explanation under the switch; Settings keeps it.
  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<ReadingPath>(
          choices: [
            Choice(
              ReadingPath.full,
              l10n.pathFull,
              icon: Icons.menu_book_outlined,
            ),
            Choice(
              ReadingPath.wisdom,
              l10n.pathWisdom,
              icon: Icons.lightbulb_outline,
            ),
          ],
          selected: state.readingPath,
          onChanged: (p) => state.readingPath = p,
        ),
        if (showHint) const SizedBox(height: 6),
        if (showHint)
          Text(
            state.wisdomOnly ? l10n.pathWisdomHint : l10n.pathFullHint,
            style: TextStyle(fontSize: 13, color: Palette.muted),
          ),
      ],
    );
  }
}

/// "Listen to this chapter" (D93): opens the chapter's first verse and plays
/// on to the chapter's end, the whole chapter downloading in the
/// background, also on mobile data. Shows about how long it plays and its
/// size, from the audio list.
class _ListenToChapter extends StatelessWidget {
  const _ListenToChapter({required this.verses});
  final List<Verse> verses;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final listen = ListenScope.read(context);
    if (listen == null || verses.isEmpty) return const SizedBox.shrink();
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final font = bodyFontOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: OutlinedButton(
        key: const ValueKey('listen-chapter'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.teal,
          minimumSize: const Size.fromHeight(56),
          side: BorderSide(color: Palette.teal, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        onPressed: () {
          final first = verses.first;
          state.chapterListenAt = AppScope.library(context)
              .groupOf(first)
              .first
              .id;
          openVerse(context, first);
        },
        child: Row(
          children: [
            const Icon(Icons.headphones_outlined, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.listenChapter,
                    style: TextStyle(
                      fontFamily: font,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  FutureBuilder<int?>(
                    future: listen.downloadSize(
                      [for (final v in verses) v.id],
                      lang,
                      state.sanskritVoice,
                    ),
                    builder: (context, snap) {
                      final bytes = snap.data;
                      if (bytes == null) return const SizedBox.shrink();
                      final minutes =
                          (listen
                                      .estimate(
                                        bytes,
                                        verses.length,
                                        state.sanskritVoice,
                                      )
                                      .inSeconds /
                                  60)
                              .ceil();
                      final mb = bytes / (1024 * 1024);
                      final size = mb < 10
                          ? '${mb.toStringAsFixed(1)} MB'
                          : '${mb.round()} MB';
                      return Text(
                        l10n.listenChapterAbout(
                          context.digits('$minutes'),
                          context.digits(size),
                        ),
                        style: TextStyle(
                          fontFamily: font,
                          fontSize: 15,
                          color: Palette.muted,
                        ),
                      );
                    },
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
