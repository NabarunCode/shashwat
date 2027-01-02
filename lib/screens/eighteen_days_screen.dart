import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../audio/listen_controller.dart';
import '../data/eighteen_days.dart';
import '../data/models.dart';
import '../data/picture_crops.dart';
import '../data/verse_text.dart';
import '../share/share_card.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/chapter_wheel.dart';
import '../widgets/full_nav_bar.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/reading_controls.dart';
import '../widgets/screen_shape.dart';
import '../widgets/verse_frame.dart';
import 'read_screen.dart';
import 'simple_home.dart';
import 'verse_screen.dart';

// The Gita in 18 days (D121, his pick 2 Jan 2027): one chapter's five key
// verses a day, started any time from Chapters. A missed day changes nothing,
// and nothing counts days by the calendar.

const _routeName = 'eighteen-days';

/// Opens the page of [day]. Pages of other days under it close, so Back never
/// walks through day after day. [fromVerse]: the day's last verse is on
/// screen; it closes too.
void openDay(BuildContext context, int day, {bool fromVerse = false}) =>
    _open(context, DayScreen(day: day), fromVerse: fromVerse);

void _open(BuildContext context, Widget page, {bool fromVerse = false}) =>
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: _routeName),
        builder: (_) => page,
      ),
      (r) => r.isFirst || (!fromVerse && r.settings.name != _routeName),
    );

/// At the top of Chapters, in both views: what it is, before the start;
/// one row with the day after it.
class DaysCard extends StatelessWidget {
  const DaysCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final library = AppScope.library(context);
    // The bundled sample has only a few verses.
    if (library.isSample) return const SizedBox.shrink();
    if (state.daysStarted) {
      final done = state.daysDone;
      final day = state.daysCurrent;
      return Card(
        key: const ValueKey('days-card'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          leading: ExcludeSemantics(
            child: ChapterWheel(
              size: 34,
              finished: done,
              current: day,
              semanticLabel: '',
            ),
          ),
          title: Text(
            l10n.daysTitle,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Palette.teal,
            ),
          ),
          subtitle: Text(
            day == null
                ? l10n.daysAllDone
                : '${l10n.daysDayOf(context.digits(day))} · '
                      '${library.chapter(day)?.displayName(lang) ?? ''}',
            style: TextStyle(fontSize: 14, color: Palette.muted),
          ),
          trailing: Icon(Icons.chevron_right, color: Palette.muted),
          onTap: () {
            if (day == null) return _open(context, const AllDaysScreen());
            // Stopped for now: coming back to it carries on.
            state.daysOn = true;
            openDay(context, day);
          },
        ),
      );
    }
    return Material(
      key: const ValueKey('days-card'),
      color: Palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Palette.saffron, width: 1.5),
      ),
      child: InkWell(
        onTap: () {
          state.daysOn = true;
          openDay(context, 1);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Short phones: no picture, or no chapter would show under it.
            if (MediaQuery.sizeOf(context).height >= VerseFrame.compactHeight)
              SizedBox(
                height: 112,
                child: Image.asset(
                  dayPicture(18),
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, 0.1),
                  excludeFromSemantics: true,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.daysTitle,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Palette.textBright,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.daysCardText,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.4,
                      color: Palette.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.daysStart,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Palette.saffron,
                    ),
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

/// "Day 4 of 18" beside "Today's verse" once started, and beside a day's own
/// verses in Simple view. Opens the day's page.
class DayButton extends StatelessWidget {
  const DayButton({super.key, required this.day});
  final int day;

  @override
  Widget build(BuildContext context) {
    final done = AppScope.state(context).daysDone.contains(day);
    return MediaQuery.withClampedTextScaling(
      // The label beside it must stay readable at the phone's largest text.
      maxScaleFactor: 1.3,
      child: TextButton(
        key: const ValueKey('day-button'),
        style: TextButton.styleFrom(
          foregroundColor: Palette.teal,
          backgroundColor: Palette.surface.withValues(alpha: 0.88),
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
          side: BorderSide(color: Palette.outline),
          shape: const StadiumBorder(),
          textStyle: TextStyle(
            fontFamily: bodyFontOf(context),
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => openDay(context, day),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (done) ...[
              Icon(Icons.check_circle, size: 18, color: Palette.saffron),
              const SizedBox(width: 6),
            ],
            Text(context.l10n.daysDayOf(context.digits(day)), maxLines: 1),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}

/// On a day's last verse, once the whole day is read: the day is done, and
/// the next one is a tap away, now or whenever.
class DayDoneLink extends StatelessWidget {
  const DayDoneLink({super.key, required this.day});
  final int day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    if (!state.daysDone.contains(day)) return const SizedBox.shrink();
    final next = state.daysCurrent;
    return Padding(
      padding: const EdgeInsets.only(top: VerseFrame.gap),
      child: TextButton.icon(
        key: const ValueKey('day-done'),
        style: TextButton.styleFrom(
          foregroundColor: Palette.teal,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: Palette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: TextStyle(
            fontFamily: bodyFontOf(context),
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => next == null
            ? _open(context, const DaysFinishedScreen(), fromVerse: true)
            : openDay(context, next, fromVerse: true),
        icon: Icon(Icons.check_circle, size: 22, color: Palette.saffron),
        label: Text(
          next == null
              ? l10n.daysAllDone
              : '${l10n.daysDayDone(context.digits(day))} · '
                    '${l10n.daysGoTo(context.digits(next))}',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Full view keeps its bar on these pages too (D52).
class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.controls});
  final Widget child;

  /// Pinned over the bar.
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final full = AppScope.state(context).mode == AppMode.full;
    final sideways = ScreenShape.of(context) == ScreenShape.sideways;
    final bar = full && !sideways;
    return AutoHideLinks(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full && sideways) const FullSideBar(closesRoute: true),
          Expanded(
            child: Scaffold(
              body: child,
              bottomNavigationBar: !bar && controls == null
                  ? null
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (controls != null)
                          bar
                              ? MediaQuery.removePadding(
                                  context: context,
                                  removeBottom: true,
                                  child: controls!,
                                )
                              : SafeArea(top: false, child: controls!),
                        if (bar)
                          const HidingNavBar(
                            child: FullNavBar(closesRoute: true),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One day: its picture, a few sentences, its five verses and Listen.
class DayScreen extends StatefulWidget {
  const DayScreen({super.key, required this.day});
  final int day;

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  final _scroll = ScrollController();

  /// The picture has scrolled away under the title.
  final _closed = ValueNotifier(false);
  double _room = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _closed.value = _scroll.offset > _room - 30);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _closed.dispose();
    super.dispose();
  }

  void _openAt(Verse verse, {bool listen = false}) {
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    if (listen) state.chapterListenAt = verse.id;
    openVerse(
      context,
      verse,
      within: [
        for (final id in dayVerseIds(widget.day))
          ...library.groupOf(library.byId(id)!),
      ],
      title: context.l10n.daysDayOf(context.digits(widget.day)),
      day: widget.day,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final day = widget.day;
    final verses = [for (final id in dayVerseIds(day)) library.byId(id)!];
    final read = state.daysRead;
    final done = state.daysDone.contains(day);
    final next = state.daysCurrent;
    final media = MediaQuery.of(context);
    final side = pageSide(context, phone: VerseFrame.side);
    const bar = 56.0;
    final height = VerseFrame.compact(context)
        ? bar
        : (media.size.width * 0.62)
              .clamp(bar, media.size.height * 0.29)
              // Whole pixels: no line under the picture.
              .floorToDouble();
    _room = height - bar;

    final picture = Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          dayPicture(day),
          fit: BoxFit.cover,
          alignment: Alignment(pictureCrops[dayPictureId(day)] ?? 0, 0),
          excludeFromSemantics: true,
        ),
        // Dark behind Back and the title; fading into the page below.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xC8071C1F), Color(0x90071C1F), Color(0x00071C1F)],
              stops: [0, 0.32, 0.6],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.ground.withValues(alpha: 0), Palette.ground],
              stops: const [0.62, 0.97],
            ),
          ),
        ),
      ],
    );

    return _Frame(
      controls: _controls(context, verses, read, done, next),
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          ValueListenableBuilder<bool>(
            valueListenable: _closed,
            builder: (context, closed, _) {
              final plain = closed || _room <= 0;
              return SliverAppBar(
                pinned: true,
                toolbarHeight: bar,
                expandedHeight: height,
                backgroundColor: Palette.ground,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                foregroundColor: plain ? Palette.textBright : Colors.white,
                systemOverlayStyle: plain && !Palette.isDark
                    ? SystemUiOverlayStyle.dark
                    : SystemUiOverlayStyle.light,
                title: Text(
                  l10n.daysTitle,
                  style: TextStyle(
                    color: plain ? Palette.textBright : Colors.white,
                  ),
                ),
                flexibleSpace: _room <= 0
                    ? null
                    : FlexibleSpaceBar(
                        background: picture,
                        collapseMode: CollapseMode.parallax,
                      ),
              );
            },
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 0, side, 20),
            sliver: SliverList.list(
              children: [
                Text(
                  l10n.daysDayOf(context.digits(day)),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Palette.saffron,
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    library.chapter(day)?.displayName(lang) ?? '',
                    style: TextStyle(
                      fontSize: 27,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: Palette.textBright,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dayIntro(day, lang),
                  key: const ValueKey('day-intro'),
                  style: TextStyle(
                    // Follows A+, as every reading text does.
                    fontSize: 18 * state.textScale,
                    height: 1.5,
                    color: Palette.text,
                  ),
                ),
                const SizedBox(height: 14),
                for (final v in verses) ...[
                  const Divider(height: 1),
                  _VerseRow(
                    verse: v,
                    read: read.contains(v.id),
                    onTap: () => _openAt(v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Listen to the day, and all 18 days. Once the day is done the next day
  /// is the main button, with Listen small beside it.
  Widget _controls(
    BuildContext context,
    List<Verse> verses,
    Set<String> read,
    bool done,
    int? next,
  ) {
    final l10n = context.l10n;
    final font = bodyFontOf(context);
    final day = widget.day;
    // Half read: Listen carries on from the first verse still to read.
    final from = verses.firstWhere(
      (v) => !read.contains(v.id),
      orElse: () => verses.first,
    );
    final canListen = ListenScope.read(context) != null;
    void listen() => _openAt(from, listen: true);
    final onward = done && next != null;
    final label = onward
        ? l10n.daysGoTo(context.digits(next))
        : l10n.daysListen(context.digits(day));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: 1, thickness: 1, color: Palette.line),
        Padding(
          padding: EdgeInsets.fromLTRB(
            pageSide(context, phone: VerseFrame.side),
            VerseFrame.controlsTop,
            pageSide(context, phone: VerseFrame.side),
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canListen || onward)
                Row(
                  children: [
                    if (onward && canListen) ...[
                      BigButton(
                        key: const ValueKey('day-listen'),
                        label: l10n.daysListen(context.digits(day)),
                        icon: Icons.headphones_outlined,
                        border: Palette.teal,
                        onTap: listen,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        key: ValueKey(onward ? 'day-next' : 'day-listen'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Palette.saffron,
                          foregroundColor: Palette.isDark
                              ? Palette.ground
                              : Colors.white,
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: TextStyle(
                            fontFamily: font,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: onward
                            ? () => openDay(context, next)
                            : listen,
                        icon: Icon(
                          onward
                              ? Icons.arrow_forward_rounded
                              : Icons.headphones_outlined,
                          size: 24,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              TextButton(
                key: const ValueKey('days-all'),
                style: TextButton.styleFrom(
                  foregroundColor: Palette.teal,
                  minimumSize: const Size.fromHeight(48),
                  textStyle: TextStyle(fontFamily: font, fontSize: 17),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: _routeName),
                    builder: (_) => const AllDaysScreen(),
                  ),
                ),
                child: Text(l10n.daysAll),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({
    required this.verse,
    required this.read,
    required this.onTap,
  });
  final Verse verse;
  final bool read;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.language(context);
    final group = AppScope.library(context).groupOf(verse);
    final text = textForGroup(group, TranslationMode.plain, lang).text ?? '';
    return InkWell(
      key: ValueKey('day-verse-${verse.id}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            VerseNumber(
              group: group,
              color: read ? Palette.saffron : Palette.teal,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                // The speaker is named on the verse's own page.
                text.replaceFirst(speakerPrefix, ''),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, color: Palette.mutedSoft),
              ),
            ),
            if (read) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, size: 20, color: Palette.saffron),
            ],
          ],
        ),
      ),
    );
  }
}

/// All 18 days around the wheel. Any day can be opened, in any order.
class AllDaysScreen extends StatelessWidget {
  const AllDaysScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    final lang = AppScope.language(context);
    final done = state.daysDone;
    final next = state.daysCurrent;
    final read = state.daysRead;
    final side = pageSide(context);
    Widget link(Key key, String text, VoidCallback onTap) => TextButton(
      key: key,
      style: TextButton.styleFrom(
        foregroundColor: Palette.muted,
        minimumSize: const Size.fromHeight(48),
        textStyle: TextStyle(fontFamily: bodyFontOf(context), fontSize: 17),
      ),
      onPressed: onTap,
      child: Text(text, textAlign: TextAlign.center),
    );
    return _Frame(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: Palette.ground,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: Text(l10n.daysTitle),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 12, side, 20),
            sliver: SliverList.list(
              children: [
                Center(
                  child: ChapterWheel(
                    size: 190,
                    finished: done,
                    current: next,
                    progress: {
                      for (var d = 1; d <= 18; d++)
                        d:
                            dayVerseIds(d).where(read.contains).length /
                            dayVerseIds(d).length,
                    },
                    seen: state.daysWheelSeen,
                    onSeen: (v) => state.daysWheelSeen = v,
                    semanticLabel: '',
                  ),
                ),
                const SizedBox(height: 16),
                if (done.isNotEmpty)
                  Text(
                    done.length == 18
                        ? l10n.daysAllDone
                        : done.length == 1
                        ? l10n.daysOneDone
                        : l10n.daysDone(context.digits(done.length)),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: Palette.textBright,
                    ),
                  ),
                if (next != null)
                  Text(
                    l10n.daysReady(context.digits(next)),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, color: Palette.muted),
                  ),
                const SizedBox(height: 16),
                for (var d = 1; d <= 18; d++) ...[
                  if (d > 1 && d != next && d - 1 != next)
                    const Divider(height: 1),
                  _DayRow(
                    day: d,
                    name: library.chapter(d)?.displayName(lang) ?? '',
                    done: done.contains(d),
                    next: d == next,
                  ),
                ],
                const SizedBox(height: 12),
                if (next == null)
                  link(const ValueKey('days-again'), l10n.daysAgain, () {
                    state.restartDays();
                    openDay(context, 1);
                  })
                else if (state.daysOn)
                  link(const ValueKey('days-stop'), l10n.daysStop, () {
                    final messenger = ScaffoldMessenger.of(context);
                    state.daysOn = false;
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(l10n.daysStopped)));
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.name,
    required this.done,
    required this.next,
  });
  final int day;
  final String name;
  final bool done, next;

  @override
  Widget build(BuildContext context) => Material(
    color: next ? Palette.surface : Colors.transparent,
    clipBehavior: Clip.antiAlias,
    shape: next ? openShape() : null,
    child: InkWell(
      key: ValueKey('day-$day'),
      onTap: () {
        AppScope.state(context).daysOn = true;
        openDay(context, day);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(
                done
                    ? Icons.check_circle
                    : next
                    ? Icons.play_circle_fill_rounded
                    : Icons.circle_outlined,
                size: 26,
                color: done
                    ? Palette.saffron
                    : next
                    ? Palette.teal
                    : Palette.outline,
                semanticLabel: done
                    ? context.l10n.daysDayDone(context.digits(day))
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(fontSize: 18, color: Palette.text),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                context.l10n.daysDay(context.digits(day)),
                style: TextStyle(fontSize: 16, color: Palette.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// After the last day: the whole wheel in saffron, a picture to share and
/// the full reading as the next step.
class DaysFinishedScreen extends StatefulWidget {
  const DaysFinishedScreen({super.key});

  @override
  State<DaysFinishedScreen> createState() => _DaysFinishedScreenState();
}

class _DaysFinishedScreenState extends State<DaysFinishedScreen> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    final l10n = context.l10n;
    final lang = AppScope.language(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final card = ShareCard(
        title: l10n.daysTitle,
        meaning: l10n.daysShareText,
        sanskrit: null,
        picture: dayPicture(18),
        appName: l10n.appName,
        bengali: lang == ContentLanguage.bn,
      );
      final png = await renderShareCard(context, card);
      await ShareVerseButton.sender(png, shareCaption(card, lang));
    } catch (e) {
      debugPrint('Share failed: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final font = bodyFontOf(context);
    final side = pageSide(context, phone: 24, max: 480);
    return _Frame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: Palette.isDark ? 0.2 : 0.3,
            child: Image.asset(
              dayPicture(18),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButton(),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(side, 0, side, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: ChapterWheel(
                              size: 220,
                              finished: {for (var d = 1; d <= 18; d++) d},
                              semanticLabel: '',
                            ),
                          ),
                          const SizedBox(height: 28),
                          Semantics(
                            header: true,
                            child: Text(
                              l10n.daysFinishTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 27,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: Palette.textBright,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.daysFinishText,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Palette.text),
                          ),
                          const SizedBox(height: 28),
                          FilledButton.icon(
                            key: const ValueKey('days-share'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Palette.saffron,
                              foregroundColor: Palette.isDark
                                  ? Palette.ground
                                  : Colors.white,
                              minimumSize: const Size.fromHeight(56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: TextStyle(
                                fontFamily: font,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: _share,
                            icon: const Icon(Icons.share_outlined, size: 22),
                            label: Text(l10n.daysShare),
                          ),
                          TextButton(
                            key: const ValueKey('days-every-verse'),
                            style: TextButton.styleFrom(
                              foregroundColor: Palette.teal,
                              minimumSize: const Size.fromHeight(48),
                              textStyle: TextStyle(
                                fontFamily: font,
                                fontSize: 17,
                              ),
                            ),
                            onPressed: () {
                              final state = AppScope.state(context);
                              state.readingPath = ReadingPath.full;
                              openVerse(
                                context,
                                AppScope.library(context).verses.first,
                              );
                            },
                            child: Text(l10n.daysEveryVerse),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
