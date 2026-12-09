import 'package:material_ui/material_ui.dart';

import '../data/chapter_notes.dart';
import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/choice_row.dart';
import '../widgets/l10n_ext.dart';
import 'verse_screen.dart';

/// Read tab: the 18 chapters, then the verses of one chapter.
class ReadTab extends StatelessWidget {
  const ReadTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final wisdomOnly = AppScope.state(context).wisdomOnly;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: library.chapters.length + 1,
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
                  l10n.navRead,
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
                const ReadingPathSwitch(),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: Icon(Icons.star_rounded, color: Palette.saffron),
                    title: Text(
                      l10n.favourites,
                      style: const TextStyle(fontSize: 17),
                    ),
                    trailing: Text(
                      context.digits(AppScope.state(context).favourites.length),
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
            ),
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
            style: const TextStyle(fontSize: 17),
          ),
          subtitle: Text(
            [
                  if (c.nameIast != null && lang == ContentLanguage.en)
                    c.nameIast!,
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
                ].join(' · ') +
                (chapterNote(c.number, lang) == null
                    ? ''
                    : '\n${chapterNote(c.number, lang)}'),
            style: TextStyle(color: Palette.muted, height: 1.35),
          ),
          isThreeLine: true,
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
    return Scaffold(
      appBar: AppBar(title: Text(chapter.displayName(lang))),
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
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) => VerseListTile(
                verse: rows[i],
                read: read.contains(rows[i].id),
                onTap: () => openVerse(
                  context,
                  rows[i],
                  within: verses,
                  title: chapter.displayName(lang),
                ),
              ),
            ),
    );
  }
}

/// One verse in a list: its number, the meaning in the chosen language
/// (two lines), and the first line of the Sanskrit under it, small. The
/// meaning comes first, as on the verse screen (D18).
class VerseListTile extends StatelessWidget {
  const VerseListTile({
    super.key,
    required this.verse,
    required this.onTap,
    this.read = false,
  });

  final Verse verse;
  final VoidCallback onTap;
  final bool read;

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
      trailing: fav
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.favourites)),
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
                read: state.readVerses.contains(verses[i].id),
                onTap: () => openVerse(
                  context,
                  verses[i],
                  within: verses,
                  title: l10n.favourites,
                ),
              ),
            ),
    );
  }
}

/// Full reading or Wisdom path, with a one-line explanation of the choice.
class ReadingPathSwitch extends StatelessWidget {
  const ReadingPathSwitch({super.key});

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
        const SizedBox(height: 6),
        Text(
          state.wisdomOnly ? l10n.pathWisdomHint : l10n.pathFullHint,
          style: TextStyle(fontSize: 13, color: Palette.muted),
        ),
      ],
    );
  }
}
