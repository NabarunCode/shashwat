import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/festivals.dart';
import '../data/models.dart';
import '../data/verse_text.dart';
import '../screens/verse_screen.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';
import 'swipe_effect.dart';
import 'verse_frame.dart';

/// A festival's greeting above the verse of the day (D118), in both views:
/// on that day only, until the reader closes it. A tap opens the verse it
/// quotes. On any other day it takes no room and does no work.
class FestivalCard extends StatelessWidget {
  const FestivalCard({super.key, required this.day});

  /// The day the page shows.
  final DateTime day;

  static const pictureWidth = 118.0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final festival = festivalOn(day);
    final card = festival == null || state.festivalClosed(day)
        ? null
        : _card(context, festival);
    final child = card == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(bottom: VerseFrame.gap),
            child: card,
          );
    if (festival == null || reduceMotion(context)) return child;
    // Closing folds it away, so the verse below rises instead of jumping.
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: child,
    );
  }

  Widget? _card(BuildContext context, Festival festival) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final verse = AppScope.library(context).byId(festival.verseId);
    if (verse == null) return null;
    final plain = textForGroup(
      [verse],
      TranslationMode.plain,
      AppScope.language(context),
    ).text;
    // Grows with A+ up to 1.3x: past that the verse of the day below would
    // leave the screen.
    final grow = math.min(state.textScale, 1.3);
    return Material(
      key: const ValueKey('festival-card'),
      color: Palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VerseFrame.pictureRadius),
        side: BorderSide(color: Palette.line),
      ),
      child: Stack(
        children: [
          InkWell(
            onTap: () => openVerse(context, verse),
            child: Stack(
              children: [
                // Big text on a small phone: the words need the room (D68).
                if (!VerseFrame.compact(context))
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: pictureWidth,
                    child: Image.asset(
                      festival.art,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    VerseFrame.compact(context) ? 14 : pictureWidth + 14,
                    12,
                    14,
                    12,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          // Room for the close button.
                          padding: const EdgeInsets.only(right: 34),
                          child: Text(
                            festival.greeting(l10n),
                            style: TextStyle(
                              fontSize: 20 * grow,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: Palette.saffron,
                            ),
                          ),
                        ),
                        if (plain != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            festival.quote(plain),
                            style: TextStyle(
                              fontSize: 17 * grow,
                              height: 1.4,
                              color: Palette.textBright,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.verseLabel} ${context.verseLabel([verse])}',
                          style: TextStyle(
                            fontSize: 16 * grow,
                            fontWeight: FontWeight.w600,
                            color: Palette.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              key: const ValueKey('festival-close'),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: Icon(Icons.close, size: 22, color: Palette.muted),
              onPressed: () => state.closeFestival(day),
            ),
          ),
        ],
      ),
    );
  }
}
