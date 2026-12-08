import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/chapter_wheel.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/mode_switch.dart';
import '../widgets/picture_card.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/weekly_rhythm.dart';
import 'coming_soon.dart';
import 'read_screen.dart';
import 'settings_screen.dart';
import 'verse_screen.dart';

/// Full mode: bottom bar with Today, Read, Listen, Cards, Feelings.
class FullHome extends StatefulWidget {
  const FullHome({super.key});

  @override
  State<FullHome> createState() => _FullHomeState();
}

class _FullHomeState extends State<FullHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = [
      const TodayTab(),
      const ReadTab(),
      ComingSoon(title: l10n.navListen, icon: Icons.headphones_outlined),
      ComingSoon(title: l10n.navCards, icon: Icons.style_outlined),
      ComingSoon(title: l10n.navFeelings, icon: Icons.favorite_border),
    ];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _tab, children: pages),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.wb_sunny_outlined),
              label: l10n.navToday,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              label: l10n.navRead,
            ),
            NavigationDestination(
              icon: const Icon(Icons.headphones_outlined),
              label: l10n.navListen,
            ),
            NavigationDestination(
              icon: const Icon(Icons.style_outlined),
              label: l10n.navCards,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border),
              label: l10n.navFeelings,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Today screen from design/Main.dc.html.
class TodayTab extends StatelessWidget {
  const TodayTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final verse = library.today(state.now, state.firstLaunch);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat('EEE, d MMM', locale).format(state.now);

    final read = state.readVerses;
    final finished = <int>{
      for (final c in library.chapters)
        if (c.verseCount > 0 &&
            library.inChapter(c.number).length >= c.verseCount &&
            library.inChapter(c.number).every((v) => read.contains(v.id)))
          c.number,
    };
    final current = verse.chapter;
    final chapterName =
        library.chapter(current)?.displayName(lang) ??
        l10n.chapterTitle(context.digits(current));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.appName,
                    style: TextStyle(
                      fontFamily: titleFont,
                      fontSize: 24,
                      height: 1.2,
                      color: Palette.saffron,
                    ),
                  ),
                  Text(
                    date,
                    style: TextStyle(fontSize: 13, color: Palette.muted),
                  ),
                ],
              ),
            ),
            const LanguageButton(),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: l10n.settings,
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
              icon: const Icon(Icons.settings_outlined, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: Palette.surface,
                side: BorderSide(color: Palette.line),
                minimumSize: const Size(44, 44),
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
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              backgroundColor: Palette.surface,
              foregroundColor: Palette.saffron,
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
        TodayVerseCard(verse: verse),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        ChapterWheel(
                          finished: finished,
                          current: current,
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
                              TextSpan(text: ' ${l10n.chaptersWord}\n'),
                              TextSpan(
                                text: l10n.nowChapter(chapterName),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Palette.muted,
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
              if (state.showRhythm) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                      child: WeeklyRhythm(
                        days: state.thisWeek(),
                        todayIndex: state.todayIndex,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (state.showCards) ...[
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: const _CardStack(),
              title: Text(
                l10n.cardsCount(context.digits(0), context.digits(700)),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.cardsRecallSoon,
                style: TextStyle(fontSize: 13, color: Palette.muted),
              ),
              trailing: Icon(Icons.chevron_right, color: Palette.muted),
              onTap: () =>
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.comingSoon))),
            ),
          ),
        ],
      ],
    );
  }
}

class _CardStack extends StatelessWidget {
  const _CardStack();

  @override
  Widget build(BuildContext context) {
    Widget card(Color c) => Container(
      width: 30,
      height: 40,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Palette.surface, width: 2),
      ),
    );
    return SizedBox(
      width: 50,
      child: Stack(
        children: [
          card(Palette.teal),
          Positioned(left: 10, child: card(Palette.saffron)),
          Positioned(left: 20, child: card(Palette.rose)),
        ],
      ),
    );
  }
}

/// Today's verse card: picture, Sanskrit, translation mode switch, Listen,
/// Read the verse, and Continue the reading.
class TodayVerseCard extends StatelessWidget {
  const TodayVerseCard({super.key, required this.verse});

  final Verse verse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final mode = state.translationMode;
    final group = AppScope.library(context).groupOf(verse);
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
                    l10n.todayBadge(id),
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
                  child: VerseTextView(text: shown, compact: true),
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
                      fontSize: 15,
                      height: 1.5,
                      color: Palette.sanskrit,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: TextStyle(
                            fontFamily: bodyFontOf(context),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => showAudioSoon(context),
                        icon: const Icon(Icons.play_arrow),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.listenSoon, maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: Palette.teal,
                          side: BorderSide(color: Palette.teal),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: TextStyle(
                            fontFamily: bodyFontOf(context),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => openVerse(context, group.first),
                        child: Text(
                          l10n.readTheVerse,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
                if (verse.hasPassage) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: Palette.saffron,
                        textStyle: TextStyle(
                          fontFamily: bodyFontOf(context),
                          fontSize: 14,
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      onPressed: () => openPassage(context, verse),
                      icon: const Icon(Icons.chevron_right, size: 18),
                      label: Text(
                        l10n.continueReading(
                          context.digits(verse.passageStart!),
                          context.digits(verse.passageEnd!),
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
    );
  }

  static void openPassage(BuildContext context, Verse verse) {
    final library = AppScope.library(context);
    final list = library.passageOf(
      verse,
      wisdomOnly: AppScope.state(context).wisdomOnly,
    );
    openVerse(
      context,
      verse,
      within: list,
      title: context.l10n.passageTitle(
        context.digits(verse.passageStart!),
        context.digits(verse.passageEnd!),
      ),
    );
  }
}
