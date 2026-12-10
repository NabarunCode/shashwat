import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'first_use_hints.dart';
import 'l10n_ext.dart';

/// Header button shape shared by Language, Text size and Settings, so the
/// three always match: a 56 px circle, the same in Simple and Full view
/// (Nabarun, 8 to 9 Dec 2026; replaces the captioned squares from D23 and
/// keeps their size).
ShapeBorder get headerButtonShape =>
    CircleBorder(side: BorderSide(color: Palette.line));

const double headerButtonSide = 56;

/// One header button: [child] centred in the shared round shape.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = headerButtonShape;
    return Semantics(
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
              dimension: headerButtonSide,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// A+ with the current level under it ("1×", "1.25×" ...). Each tap goes
/// one step bigger, and from the biggest back to 1×.
class TextSizeButton extends StatelessWidget {
  const TextSizeButton({super.key});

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
    final button = HeaderButton(
      tooltip: context.l10n.textSizeLevel(level),
      onTap: state.cycleTextSize,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            glyph,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 20,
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
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: Palette.saffron,
            ),
          ),
        ],
      ),
    );
    // A pulse and a one-line bubble the first time (D38).
    return HintTarget(kind: HintKind.textSize, child: button);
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
