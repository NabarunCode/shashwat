import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Header button shape shared by Language, Text size and Settings, so the
/// three always match: a 44 px circle in Full view, a 56 px rounded square
/// in Simple view.
ShapeBorder headerButtonShape({required bool big}) => big
    ? RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Palette.line, width: 2),
      )
    : CircleBorder(side: BorderSide(color: Palette.line));

double headerButtonSide({required bool big}) => big ? 56 : 48;

/// One header button: [child] centred in the shared shape.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.big = false,
    this.caption,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final bool big;

  /// A word under the button (Simple view), so its use is never a guess.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final shape = headerButtonShape(big: big);
    final side = headerButtonSide(big: big);
    final button = Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Palette.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox.square(
              dimension: side,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
    if (caption == null) return button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: 2),
        SizedBox(
          width: side + 8,
          child: Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: 13, color: Palette.mutedSoft),
          ),
        ),
      ],
    );
  }
}

/// A+ with the current level under it ("1×", "1.25×" ...). Each tap goes
/// one step bigger, and from the biggest back to 1×.
class TextSizeButton extends StatelessWidget {
  const TextSizeButton({super.key, this.big = false});
  final bool big;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final glyph = switch (lang) {
      ContentLanguage.en => 'A+',
      ContentLanguage.hi => 'अ+',
      ContentLanguage.bn => 'অ+',
    };
    final level = state.textScaleLabel;
    return HeaderButton(
      big: big,
      caption: big ? context.l10n.captionText : null,
      tooltip: context.l10n.textSizeLevel(level),
      onTap: state.cycleTextSize,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            glyph,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: big ? 20 : 15,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: Palette.text,
            ),
          ),
          Text(
            level,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'Hind',
              fontSize: big ? 13 : 10,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: Palette.saffron,
            ),
          ),
        ],
      ),
    );
  }
}

/// Star that adds or removes a verse from Favourites.
class FavouriteButton extends StatelessWidget {
  const FavouriteButton({super.key, required this.verseId, this.size = 26});
  final String verseId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    final on = state.isFavourite(verseId);
    final l10n = context.l10n;
    return IconButton(
      tooltip: on ? l10n.removeFavourite : l10n.addFavourite,
      isSelected: on,
      onPressed: () => state.toggleFavourite(verseId),
      icon: Icon(
        on ? Icons.star_rounded : Icons.star_outline_rounded,
        size: size,
        color: on ? Palette.saffron : Palette.muted,
      ),
    );
  }
}
