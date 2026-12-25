import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/settings_screen.dart';
import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';
import 'language_picker.dart';
import 'reading_controls.dart';
import 'screen_shape.dart';
import 'swipe_effect.dart';

/// One frame for every verse screen (D56, 12 Dec 2026): Simple home, Full's
/// Daily verse and the verse screen take their sizes from here, so they
/// cannot drift apart again. Nabarun found Full's title smaller, its verse
/// in a bordered card and its text smaller than Simple's on code 30.
abstract final class VerseFrame {
  /// Left and right margin of the header, the verse and the controls.
  static const side = 20.0;

  /// Corner radius of the picture.
  static const pictureRadius = 20.0;

  /// Space between heading, picture and meaning.
  static const gap = 14.0;

  /// Space between the divider and Previous / Next.
  static const controlsTop = 12.0;

  /// Space under Listen (and its links) at the bottom.
  static const controlsBottom = 12.0;

  /// The meaning: Simple's reading size (20 px at 1x, D21) plus 2.
  static double meaning(AppState s) => s.simpleTextSize + 2;
  static const meaningHeight = 1.5;

  /// The Sanskrit under it.
  static double sanskrit(AppState s) => s.simpleTextSize;
  static const sanskritHeight = 1.5;

  // On a tablet (D109) the page has room: wider margins and larger text.
  // Phones, and a pane no wider than a phone, keep the sizes above.
  static ({double side, double meaning, double sanskrit}) _room(
    BuildContext context,
  ) {
    final shape = ScreenShape.of(context);
    final width = shape.tablet ? MediaQuery.sizeOf(context).width : 0.0;
    return switch (shape) {
      ScreenShape.upright when width >= 740 => (
        side: 56,
        meaning: 10,
        sanskrit: 8,
      ),
      ScreenShape.upright => (side: 32, meaning: 4, sanskrit: 3),
      ScreenShape.sideways when width >= 520 => (
        side: 44,
        meaning: 8,
        sanskrit: 5,
      ),
      ScreenShape.sideways when width >= 420 => (
        side: 24,
        meaning: 3,
        sanskrit: 2,
      ),
      _ => (side: side, meaning: 0, sanskrit: 0),
    };
  }

  /// [side], [meaning], [sanskrit] and the heading's text size for the page
  /// [context] is on, with a tablet's extra room (D109).
  static double sideOf(BuildContext context) => _room(context).side;
  static double meaningOf(BuildContext context) =>
      meaning(AppScope.state(context)) + _room(context).meaning;
  static double sanskritOf(BuildContext context) =>
      sanskrit(AppScope.state(context)) + _room(context).sanskrit;

  /// Notes under the meaning (translation credit, fallback note).
  static const noteSize = 17.0;

  /// The app name and date in the home header.
  static const titleSize = 28.0;
  static const dateSize = 16.0;

  /// Big text (D68): the meaning gets the room. Once app and system text
  /// together reach [compactScale], the view link leaves the pinned
  /// controls for the end of the page; on a phone shorter than
  /// [compactHeight] dp the picture slot also folds away (the picture still
  /// runs behind the header and heading). Previous, Next and Listen stay.
  static const compactHeight = 720.0;
  static const compactScale = 1.6;

  static bool _big(BuildContext context, MediaQueryData media) =>
      AppScope.state(context).textScale * media.textScaler.scale(1) >=
      compactScale;

  /// The picture slot folds away: big text on a short phone.
  static bool compact(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.size.height < compactHeight && _big(context, media);
  }

  /// The view link sits under Listen (D71, D73), except where a pinned
  /// line would leave the meaning a line or none: at big text, and on
  /// phones under [compactHeight] (D68, D71). Simple passes [whenShort]
  /// false: its link shares a row with Chapters, which stays.
  static bool linkAtEnd(BuildContext context, {bool whenShort = true}) {
    final media = MediaQuery.of(context);
    return (whenShort && media.size.height < compactHeight) ||
        _big(context, media);
  }
}

/// The home header of both views (D56): app name, date, then Language, A+
/// and Settings. One widget, so Simple and Full can never differ again.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.date});
  final String date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('home-header'),
      padding: EdgeInsets.fromLTRB(
        VerseFrame.sideOf(context),
        14,
        VerseFrame.sideOf(context),
        0,
      ),
      child: Row(
        // Top-aligned: big phone text makes the title taller, but the
        // buttons stay where they are on every screen (D56).
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Never wraps: shrinks to fit beside the header buttons.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.l10n.appName,
                    key: const ValueKey('home-title'),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: VerseFrame.titleSize,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: Palette.saffron,
                    ),
                  ),
                ),
                Text(
                  date,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: TextStyle(
                    fontSize: VerseFrame.dateSize,
                    color: Palette.mutedSoft,
                  ),
                ),
              ],
            ),
          ),
          // Keeps the title off the buttons on a small phone with big text.
          const SizedBox(width: 8),
          const LanguageButton(),
          const SizedBox(width: 8),
          const TextSizeButton(),
          const SizedBox(width: 8),
          SettingsButton(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }
}

/// The muted link that switches view: "Simple view" in Full, "Full view" in
/// Simple (D55). It sits under Listen, or at the end of the page when the
/// text is big on a short phone (D68).
class ViewLink extends StatelessWidget {
  const ViewLink({super.key, required this.toSimple, this.before});
  final bool toSimple;

  /// Runs just before the switch, e.g. so Simple opens on the verse that
  /// was on screen (D71).
  final VoidCallback? before;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Palette.muted,
        minimumSize: const Size.fromHeight(48),
        textStyle: TextStyle(fontFamily: bodyFontOf(context), fontSize: 17),
      ),
      onPressed: () {
        before?.call();
        state.mode = toSimple ? AppMode.simple : AppMode.full;
      },
      icon: Icon(
        toSimple
            ? Icons.chrome_reader_mode_outlined
            : Icons.auto_stories_outlined,
        size: 20,
      ),
      label: Text(toSimple ? l10n.switchToSimple : l10n.switchToFull),
    );
  }
}

/// Previous and Next for the pictures' see-through arrows (D73), given by
/// each verse screen around its pages.
class VerseSteps extends InheritedWidget {
  const VerseSteps({
    super.key,
    required this.onPrev,
    required this.onNext,
    required super.child,
  });
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  static VerseSteps? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VerseSteps>();

  @override
  bool updateShouldNotify(VerseSteps old) =>
      (old.onPrev == null) != (onPrev == null) ||
      (old.onNext == null) != (onNext == null);
}

/// Two small see-through arrows at the picture's sides (D73): they show
/// that the verse swipes, and step on a tap. They scroll away with the
/// picture, so they never sit on the text. TalkBack skips them: the
/// Previous and Next buttons under the verse say the same.
class PictureArrows extends StatelessWidget {
  const PictureArrows({super.key, required this.child, this.inset = 0});
  final Widget child;

  /// Room between the arrows and the picture's sides.
  final double inset;

  static const target = 48.0;

  @override
  Widget build(BuildContext context) {
    final steps = VerseSteps.of(context);
    // No arrows where the picture slot folds away at big text (D68): they
    // would land on the text.
    final sideways = ScreenShape.of(context) == ScreenShape.sideways;
    if (steps == null || (VerseFrame.compact(context) && !sideways)) {
      return child;
    }
    Widget arrow(bool next, VoidCallback? onTap) => onTap == null
        ? const SizedBox.shrink()
        : GestureDetector(
            key: ValueKey(next ? 'picture-next' : 'picture-previous'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(
              dimension: target,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.38),
                  ),
                  child: Icon(
                    next
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                    size: 28,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ),
          );
    return Stack(
      children: [
        child,
        Positioned(
          left: inset,
          top: 0,
          bottom: 0,
          child: ExcludeSemantics(
            child: Center(child: arrow(false, steps.onPrev)),
          ),
        ),
        Positioned(
          right: inset,
          top: 0,
          bottom: 0,
          child: ExcludeSemantics(
            child: Center(child: arrow(true, steps.onNext)),
          ),
        ),
      ],
    );
  }
}

/// The pinned link row (Chapters and the view link) slides away while the
/// reader scrolls the verse down and comes back on any scroll up, at the
/// top, or on a new verse (D73). Previous, Next and Listen never hide.
/// Wraps one verse screen: the scroll and its pinned controls.
class AutoHideLinks extends StatefulWidget {
  const AutoHideLinks({super.key, required this.child});
  final Widget child;

  static ValueNotifier<bool>? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AutoHideScope>()?.shown;

  @override
  State<AutoHideLinks> createState() => _AutoHideLinksState();
}

class _AutoHideLinksState extends State<AutoHideLinks> {
  final shown = ValueNotifier(true);

  bool _on(ScrollNotification n) {
    final vertical = n.metrics.axis == Axis.vertical;
    if (!vertical) {
      // A swipe to another verse: that verse starts at its top.
      if (n is ScrollEndNotification) shown.value = true;
      return false;
    }
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse) shown.value = false;
      if (n.direction == ScrollDirection.forward) shown.value = true;
    } else if (n is ScrollEndNotification &&
        n.metrics.pixels <= n.metrics.minScrollExtent) {
      // Back at the top of the verse.
      shown.value = true;
    }
    return false;
  }

  @override
  void dispose() {
    shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AutoHideScope(
    shown: shown,
    child: NotificationListener<ScrollNotification>(
      onNotification: _on,
      child: widget.child,
    ),
  );
}

class _AutoHideScope extends InheritedWidget {
  const _AutoHideScope({required this.shown, required super.child});
  final ValueNotifier<bool> shown;
  @override
  bool updateShouldNotify(_AutoHideScope old) => old.shown != shown;
}

/// The part of the pinned controls that [AutoHideLinks] may slide away.
/// Folds to nothing from the bottom up, 220 ms, or at once with "Remove
/// animations".
class HideableLinks extends StatelessWidget {
  const HideableLinks({super.key, required this.child});
  final Widget child;

  static const duration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final shown = AutoHideLinks._of(context);
    if (shown == null) return child;
    final d = reduceMotion(context) ? Duration.zero : duration;
    return ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, on, child) => ClipRect(
        child: AnimatedAlign(
          duration: d,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          heightFactor: on ? 1 : 0,
          child: AnimatedOpacity(
            duration: d,
            opacity: on ? 1 : 0,
            child: IgnorePointer(ignoring: !on, child: child),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Full view's bottom bar (Daily verse, Read, Feelings) under an
/// [AutoHideLinks]: it slides down out of the way while the reader scrolls
/// the verse down, and comes back on any scroll up, at the top, or on a new
/// verse (D73). The phone's own gesture area stays clear while it is away.
class HidingNavBar extends StatelessWidget {
  const HidingNavBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = AutoHideLinks._of(context);
    if (shown == null) return child;
    final inset = MediaQuery.paddingOf(context).bottom;
    final d = reduceMotion(context) ? Duration.zero : HideableLinks.duration;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HideableLinks(child: child),
        ValueListenableBuilder<bool>(
          valueListenable: shown,
          builder: (context, on, _) => AnimatedContainer(
            duration: d,
            curve: Curves.easeOutCubic,
            height: on ? 0 : inset,
          ),
        ),
      ],
    );
  }
}
