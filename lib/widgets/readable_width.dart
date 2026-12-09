import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Widest the app is laid out, in logical pixels (dp). Every phone is
/// narrower (most are 360 to 480 dp), so phones are unchanged. On a tablet
/// or a phone held sideways the app keeps phone-like line lengths, centred
/// on the background colour, instead of stretching text across the screen
/// (D27, 9 Dec 2026).
const double maxReadableWidth = 600;

class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxReadableWidth) return child;
    final side = (media.size.width - maxReadableWidth) / 2;
    return ColoredBox(
      color: Palette.ground,
      child: Center(
        child: SizedBox(
          width: maxReadableWidth,
          child: MediaQuery(
            // Screens inside see the narrower width, with the side insets
            // (status bar notches, gesture areas) trimmed to match.
            data: media.copyWith(
              size: Size(maxReadableWidth, media.size.height),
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
