import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/verse_text.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/mode_switch.dart';
import '../widgets/picture_card.dart';
import '../widgets/reading_controls.dart';
import '../widgets/sanskrit_text.dart';
import '../widgets/swipe_effect.dart';

/// Opens the verse screen at [verse]. Swiping moves through [within] (a
/// passage or chapter), or the whole library when it is null.
void openVerse(
  BuildContext context,
  Verse verse, {
  List<Verse>? within,
  String? title,
}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => VerseScreen(initial: verse, within: within, title: title),
    ),
  );
}

/// Listen, quiet until audio works: outlined, muted, never the main button
/// (D23). Tapping it says audio is coming; it does not count as reading.
class QuietListenButton extends StatelessWidget {
  const QuietListenButton({
    super.key,
    required this.onPressed,
    this.big = false,
  });
  final VoidCallback onPressed;
  final bool big;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      minimumSize: Size.fromHeight(big ? 52 : 48),
      foregroundColor: Palette.muted,
      side: BorderSide(color: Palette.line),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(big ? 16 : 14),
      ),
      textStyle: TextStyle(
        fontFamily: bodyFontOf(context),
        fontSize: big ? 18 : 15,
        fontWeight: FontWeight.w600,
      ),
    ),
    onPressed: onPressed,
    icon: Icon(Icons.headphones_outlined, size: big ? 24 : 20),
    label: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(context.l10n.listenSoon, maxLines: 1),
    ),
  );
}

/// "Arjuna said: ..." at the start of a translation, when the speaker label
/// above already says it.
final _speakerPrefix = RegExp(r'^[A-Z][A-Za-z ]{2,30} (said|asked|replied): ');

void showAudioSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.l10n.audioSoon)));
}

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
  });

  final Verse initial;
  final List<Verse>? within;
  final String? title;

  @override
  State<VerseScreen> createState() => _VerseScreenState();
}

class _VerseScreenState extends State<VerseScreen> {
  late List<Verse> _verses;
  late PageController _controller;
  late int _page;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _verses =
        widget.within ??
        AppScope.library(context)
            .pathVerses(wisdomOnly: AppScope.state(context).wisdomOnly);
    _page = _verses.indexWhere((v) => v.id == widget.initial.id);
    if (_page < 0) {
      _verses = [widget.initial, ..._verses];
      _page = 0;
    }
    _controller = PageController(initialPage: _page);
    _ready = true;
    _markRead();
  }

  Timer? _readTimer;

  /// Remembers the verse, so the app reopens here. It counts as read after
  /// 8 seconds on it, or when the reader moves on with Next (D23).
  void _markRead() {
    final id = _verses[_page].id;
    // After this frame, so marking progress never rebuilds during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScope.state(context).lastVerseId = id;
    });
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) AppScope.state(context).markRead(id);
    });
  }

  /// Opens this verse in Simple view (big text, Listen, Previous, Next).
  void _openSimple() {
    final state = AppScope.state(context);
    state.lastVerseId = _verses[_page].id;
    state.mode = AppMode.simple;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  void dispose() {
    _readTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) => reduceMotion(context)
      ? _controller.jumpToPage(_page + delta)
      : _controller.animateToPage(
          _page + delta,
          duration: swipeDuration,
          curve: swipeCurve,
        );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final verse = _verses[_page];
    return Scaffold(
      appBar: AppBar(
        // The verse number on top (it changes as you swipe), the chapter or
        // passage under it, small.
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.verseTitle(
                context.verseLabel(AppScope.library(context).groupOf(verse)),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (widget.title != null)
              Text(
                widget.title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: Palette.muted),
              ),
          ],
        ),
        actions: [
          FavouriteButton(verseId: verse.id),
          IconButton(
            tooltip: l10n.switchToSimple,
            onPressed: _openSimple,
            icon: const Icon(Icons.text_fields),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: TextSizeButton(),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        physics: const VersePagePhysics(),
        itemCount: _verses.length,
        onPageChanged: (i) {
          // Moving forward counts the verse just left as read.
          if (i > _page) AppScope.state(context).markRead(_verses[_page].id);
          setState(() => _page = i);
          _markRead();
        },
        itemBuilder: (context, i) => SwipePageEffect(
          controller: _controller,
          index: i,
          child: _VersePage(verse: _verses[i]),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              IconButton.outlined(
                tooltip: l10n.previousVerse,
                onPressed: _page > 0 ? () => _go(-1) : null,
                icon: const Icon(Icons.chevron_left),
                style: IconButton.styleFrom(
                  minimumSize: const Size(56, 48),
                  side: BorderSide(color: Palette.line),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QuietListenButton(
                  onPressed: () => showAudioSoon(context),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.outlined(
                tooltip: l10n.nextVerse,
                onPressed: _page < _verses.length - 1 ? () => _go(1) : null,
                icon: const Icon(Icons.chevron_right),
                style: IconButton.styleFrom(
                  minimumSize: const Size(56, 48),
                  side: BorderSide(color: Palette.teal, width: 2),
                  foregroundColor: Palette.teal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VersePage extends StatelessWidget {
  const _VersePage({required this.verse});
  final Verse verse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final mode = state.translationMode;
    final id = context.digits(verse.id);
    final useBengali = lang == ContentLanguage.bn && verse.bengali != null;
    final script = useBengali ? verse.bengali : verse.devanagari;
    final speaker = speakerLabel(context, verse.speaker);
    final scale = state.textScale;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PictureCard(
          motif: verse.pictureMotif,
          seed: verse.id,
          semanticLabel: l10n.pictureLabel(id),
          height: 150,
          borderRadius: BorderRadius.circular(18),
          chapter: verse.chapter,
        ),
        const SizedBox(height: 14),
        if (verse.isGrouped) ...[
          Text(
            l10n.groupNote(
              l10n.verseRange(
                context.digits(verse.groupStart!),
                context.digits(verse.groupEnd!),
              ),
            ),
            style: TextStyle(fontSize: 13, color: Palette.teal),
          ),
          const SizedBox(height: 6),
        ],
        if (speaker != null && verse.speakerLine != null) ...[
          Text(
            speaker,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Palette.saffron,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TranslationModeSwitch(
          value: mode,
          onChanged: (m) => state.translationMode = m,
        ),
        const SizedBox(height: 12),
        VerseTextView(
          text: textFor(verse, mode, lang),
          dropSpeaker: speaker != null && verse.speakerLine != null,
        ),
        if (script != null) ...[
          const SizedBox(height: 16),
          SanskritBlock(
            script,
            selectable: true,
            style: TextStyle(
              fontFamily: useBengali ? bodyFontFor(lang) : titleFont,
              fontSize: 19 * scale,
              height: 1.6,
              color: Palette.sanskrit,
            ),
          ),
        ],
        if (state.showRoman &&
            mode != TranslationMode.sanskrit &&
            verse.iast != null) ...[
          const SizedBox(height: 8),
          SelectableText(
            verse.iast!,
            key: const ValueKey('roman-line'),
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              fontStyle: FontStyle.italic,
              color: Palette.muted,
            ),
          ),
        ],
        if (mode != TranslationMode.word && verse.words.isNotEmpty) ...[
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
              for (final w in verse.words)
                _WordChip(
                  scale: scale,
                  sa: w.sa,
                  meaning: w.meaning[lang.name] ?? w.meaning['en'] ?? '',
                ),
            ],
          ),
        ],
      ],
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
    this.compact = false,
    this.dropSpeaker = false,
  });

  final VerseText text;
  final bool compact;

  /// Leave out "Arjuna said: " when the speaker label above shows it.
  final bool dropSpeaker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = (compact ? 16.0 : 19.0) * AppScope.state(context).textScale;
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
        Text(
          dropSpeaker
              ? text.text!.replaceFirst(_speakerPrefix, '')
              : text.text!,
          style: TextStyle(
            fontSize: size,
            height: 1.45,
            color: Palette.textBright,
            fontStyle: text.isRoman ? FontStyle.italic : FontStyle.normal,
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(note, style: TextStyle(fontSize: 14, color: Palette.muted)),
        ],
        TranslationCredit(text: text),
      ],
    );
  }
}

/// "Translation: Annie Besant, 1922" under a translation that names its source.
class TranslationCredit extends StatelessWidget {
  const TranslationCredit({super.key, required this.text, this.fontSize = 14});

  final VerseText text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final source = AppScope.library(context).source(text.sourceId);
    if (source == null || text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        context.l10n.translationCredit(source.shortCredit),
        style: TextStyle(fontSize: fontSize, color: Palette.muted),
      ),
    );
  }
}
