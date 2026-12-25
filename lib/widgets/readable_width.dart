import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'screen_shape.dart';

/// Works out the window's [ScreenShape] (D109). Tablets get the whole
/// window. A phone held sideways keeps phone-like line lengths: at most
/// [maxPhoneWidth], centred on the background colour, instead of text
/// stretched across the screen (D27, 9 Dec 2026).
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final shape = ScreenShape.forWindow(media.size);
    return ShapeScope(
      shape: shape,
      child: shape.tablet || media.size.width <= maxPhoneWidth
          ? child
          : _centred(media),
    );
  }

  Widget _centred(MediaQueryData media) {
    final side = (media.size.width - maxPhoneWidth) / 2;
    return ColoredBox(
      color: Palette.ground,
      child: Center(
        child: SizedBox(
          width: maxPhoneWidth,
          child: MediaQuery(
            // Screens inside see the narrower width, with the side insets
            // (status bar notches, gesture areas) trimmed to match.
            data: media.copyWith(
              size: Size(maxPhoneWidth, media.size.height),
              padding: media.padding.copyWith(
                left: (media.padding.left - side).clamp(0, double.infinity),
                right: (media.padding.right - side).clamp(0, double.infinity),
              ),
              viewPadding: media.viewPadding.copyWith(
                left: (media.viewPadding.left - side).clamp(0, double.infinity),
                right: (media.viewPadding.right - side).clamp(
                  0,
                  double.infinity,
                ),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
