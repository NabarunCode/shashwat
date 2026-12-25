import '../audio/listen_controller.dart';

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
import '../widgets/verse_frame.dart';
import 'full_home.dart';
import 'verse_screen.dart';

/// Read tab: the 18 chapters, then the verses of one chapter.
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Build the search index in the background as the page opens (D86).
    VerseSearch.of(AppScope.library(context))
        .warmInBackground(AppScope.language(context));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: (searching ? results.length : library.chapters.length) + 1,
      separatorBuilder: (_, i) =>
          i == 0 ? const SizedBox.shrink() : const Divider(indent: 72),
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
                      onTap: () => Navigator.of(context).push(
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
        return ListTile(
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
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => ChapterScreen(chapter: c))),
        );
      },
    );
  }
}

class ChapterScreen extends StatelessWidget {
  const ChapterScreen({super.key, required this.chapter});
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final verses = library.inChapter(
      chapter.number,
      wisdomOnly: AppScope.state(context).wisdomOnly,
    );
    // One row per linked group (D10, D29).
    final rows = groupPages(library, verses).map((g) => g.first).toList();
    final read = AppScope.state(context).readVerses;
    return AutoHideLinks(
      child: Scaffold(
        appBar: AppBar(title: Text(chapter.displayName(lang))),
        // Full view keeps its bar on every reading screen (D52).
        bottomNavigationBar: AppScope.state(context).mode == AppMode.full
            ? const HidingNavBar(child: FullNavBar(closesRoute: true))
            : null,
        body: verses.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.chapterNotBundled,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Palette.muted, fontSize: 16),
                  ),
                ),
              )
            : ListView.separated(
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
              ),
      ),
    );
  }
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
      leading: SizedBox(
        width: 52,
        child: Text(
          context.digits(group.first.id),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: Palette.teal,
          ),
        ),
      ),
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
      leading: SizedBox(
        width: 52,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.digits(group.first.id),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: read ? Palette.saffron : Palette.teal,
              ),
            ),
            // A linked group shows its range: "1.26" over "to 1.30".
            if (group.length > 1)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  context.l10n.verseRangeEnd(context.digits(group.last.id)),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    color: read ? Palette.saffron : Palette.teal,
                  ),
                ),
              ),
          ],
        ),
      ),
      title: Text(
        meaning ?? sanskrit,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 16, height: 1.35, color: Palette.text),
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

/// The verses the person starred, in book order.
class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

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
    return AutoHideLinks(
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.favourites)),
        // Full view keeps its bar on every reading screen (D52).
        bottomNavigationBar: AppScope.state(context).mode == AppMode.full
            ? const HidingNavBar(child: FullNavBar(closesRoute: true))
            : null,
        body: verses.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.favouritesEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Palette.muted, fontSize: 16),
                  ),
                ),
              )
            : ListView.separated(
                itemCount: verses.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, i) => VerseListTile(
                  verse: verses[i],
                  showStar: false,
                  read: state.readVerses.contains(verses[i].id),
                  onTap: () => openVerse(
                    context,
                    verses[i],
                    within: verses,
                    title: l10n.favourites,
                  ),
                ),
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
