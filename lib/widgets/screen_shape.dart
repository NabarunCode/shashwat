import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'verse_frame.dart';

/// How the app is laid out (D109). It follows the window, not the device:
/// a tablet sharing its screen with another app gets the layout that fits.
///
/// - [phone]: one column. Every phone, a phone held sideways, and a 7 inch
///   tablet held upright.
/// - [upright]: a tablet held upright. The picture runs across the full
///   width, one wide column of text under it.
/// - [sideways]: a tablet held sideways. Picture on the left, verse on the
///   right; Full view's bar becomes a side bar; lists show two panes.
enum ScreenShape {
  phone,
  upright,
  sideways;

  bool get tablet => this != phone;

  /// Two panes from this width (Material's "expanded" class).
  static const twoPaneWidth = 840.0;

  /// Lower windows are phones held sideways: no room for a tablet page.
  static const minHeight = 540.0;

  static ScreenShape forWindow(Size s) {
    if (s.width <= maxPhoneWidth || s.height < minHeight) return phone;
    return s.width >= twoPaneWidth && s.width > s.height ? sideways : upright;
  }

  static ScreenShape of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShapeScope>()?.shape ?? phone;
}

/// Widest one-column page, in logical pixels (dp): wider windows are either
/// tablets, or keep this width in the middle (a phone held sideways).
const double maxPhoneWidth = 600;

class ShapeScope extends InheritedWidget {
  const ShapeScope({super.key, required this.shape, required super.child});
  final ScreenShape shape;

  @override
  bool updateShouldNotify(ShapeScope old) => old.shape != shape;
}

/// Side padding that keeps a list or a page of text in a comfortable column
/// in the middle of a tablet: [phone] on phones, more on wider pages.
double pageSide(BuildContext context, {double phone = 16, double max = 680}) {
  if (!ScreenShape.of(context).tablet) return phone;
  final media = MediaQuery.of(context);
  final width = media.size.width - media.padding.horizontal;
  final side = (width - max) / 2;
  return side > phone ? side : phone;
}

/// A verse screen's frame (D109). On a tablet held sideways: [bar] (Full
/// view's side bar), then [picture] on the left half and [child], the page a
/// phone shows, on the right half. Everywhere else just [child]. Turning the
/// tablet keeps the page and all its state.
class SpreadFrame extends StatefulWidget {
  const SpreadFrame({
    super.key,
    this.bar,
    required this.picture,
    required this.child,
  });

  final Widget? bar;
  final Widget picture;
  final Widget child;

  @override
  State<SpreadFrame> createState() => _SpreadFrameState();
}

class _SpreadFrameState extends State<SpreadFrame> {
  final _page = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final page = KeyedSubtree(key: _page, child: widget.child);
    if (ScreenShape.of(context) != ScreenShape.sideways) return page;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?widget.bar,
        Expanded(child: widget.picture),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                // The page sees its own half as its screen.
                data: media
                    .removePadding(removeLeft: true)
                    .removeViewPadding(removeLeft: true)
                    .copyWith(size: Size(box.maxWidth, media.size.height)),
                child: page,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The top of a verse page: phones show the heading, then the picture;
/// upright tablets the picture first, across the full width; sideways the
/// picture has its own half, so only the heading. A festival's [card] (D118)
/// goes above the heading and brings its own gap; [above] is a link that has
/// no room in the heading, at its right end.
List<Widget> verseTop(
  BuildContext context, {
  required Widget heading,
  required Widget picture,
  Widget? card,
  Widget? above,
}) {
  const gap = SizedBox(height: VerseFrame.gap);
  if (above != null) {
    heading = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [above, heading],
    );
  }
  return switch (ScreenShape.of(context)) {
    ScreenShape.phone => [?card, heading, gap, picture, gap],
    ScreenShape.upright => [picture, gap, ?card, heading, gap],
    ScreenShape.sideways => [?card, heading, gap],
  };
}

/// A list and what is open in it, side by side (D109).
class TwoPanes extends StatelessWidget {
  const TwoPanes({super.key, required this.left, required this.right});
  final Widget left, right;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: (box.maxWidth * 0.37).clamp(320.0, 460.0), child: left),
        VerticalDivider(width: 1, thickness: 1, color: Palette.line),
        Expanded(child: right),
      ],
    ),
  );
}

/// The title over a right-hand pane, as large as the one over the list.
class PaneTitle extends StatelessWidget {
  const PaneTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: titleFont,
          fontFamilyFallback: titleFallback,
          fontSize: 24,
          color: Palette.saffron,
        ),
      ),
    ),
  );
}

/// Marks the row whose content is open beside the list.
ShapeBorder openShape() => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(16),
  side: BorderSide(color: Palette.teal, width: 2),
);
