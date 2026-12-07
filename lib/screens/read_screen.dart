import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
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
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: library.chapters.length + 1,
      separatorBuilder: (_, i) =>
          i == 0 ? const SizedBox.shrink() : const Divider(indent: 72),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              l10n.navRead,
              style: const TextStyle(
                fontFamily: titleFont,
                fontSize: 24,
                color: Palette.saffron,
              ),
            ),
          );
        }
        final c = library.chapters[i - 1];
        return ListTile(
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
              if (c.nameIast != null) c.nameIast!,
              l10n.chapterVerses(context.digits(c.verseCount)),
            ].join(' · '),
            style: const TextStyle(color: Palette.muted),
          ),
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
    final verses = library.inChapter(chapter.number);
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
                  style: const TextStyle(color: Palette.muted, fontSize: 16),
                ),
              ),
            )
          : ListView.separated(
              itemCount: verses.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final v = verses[i];
                final first = (v.sanskritFor(lang) ?? v.iast ?? '')
                    .split('\n')
                    .first;
                return ListTile(
                  leading: SizedBox(
                    width: 48,
                    child: Text(
                      context.digits(v.id),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: read.contains(v.id)
                            ? Palette.saffron
                            : Palette.teal,
                      ),
                    ),
                  ),
                  title: Text(
                    first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: lang == ContentLanguage.bn
                          ? bodyFontFor(lang)
                          : titleFont,
                      color: Palette.sanskrit,
                    ),
                  ),
                  onTap: () => openVerse(
                    context,
                    v,
                    within: verses,
                    title: chapter.displayName(lang),
                  ),
                );
              },
            ),
    );
  }
}
