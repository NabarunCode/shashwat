import 'package:flutter/gestures.dart' show Drag;
import 'package:material_ui/material_ui.dart';

import 'bleed.dart';
import 'l10n_ext.dart';
import 'picture_card.dart';
import 'screen_shape.dart';
import 'swipe_effect.dart';
import 'verse_frame.dart';

/// The left half of a verse screen on a tablet held sideways (D109): the
/// picture, painted by the [BleedBackdrop] behind it. A swipe here turns the
/// verse too, moving with the finger, and the arrows at its sides step.
class SidePicture extends StatefulWidget {
  const SidePicture({
    super.key,
    required this.controller,
    required this.chain,
    required this.verseId,
    required this.label,
    this.onPrev,
    this.onNext,
  });

  /// The verse pager in the right half.
  final PageController controller;
  final SwipeChain chain;
  final String verseId;

  /// The verse number, for screen readers.
  final String label;
  final VoidCallback? onPrev, onNext;

  @override
  State<SidePicture> createState() => _SidePictureState();
}

class _SidePictureState extends State<SidePicture> {
  Drag? _drag;

  void _start(DragStartDetails d) {
    if (!widget.controller.hasClients) return;
    final position = widget.controller.position;
    // As the pager's own drags do: a flick during a slide carries on (D54).
    widget.chain.dragFrom = position.pixels;
    _drag = position.drag(d, () => _drag = null);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: context.l10n.pictureLabel(widget.label),
    child: GestureDetector(
      key: const ValueKey('side-picture'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: (d) => _drag?.update(d),
      onHorizontalDragEnd: (d) => _drag?.end(d),
      onHorizontalDragCancel: () => _drag?.cancel(),
      child: VerseSteps(
        onPrev: widget.onPrev,
        onNext: widget.onNext,
        child: const PictureArrows(inset: 10, child: BleedPane()),
      ),
    ),
  );
}

/// Tells the backdrop which picture a verse page has while the picture has
/// its own half of the screen (D109). Outside the page's scroll view, so the
/// picture stays when the text scrolls. Nothing at all on other screens,
/// where the picture is in the page.
class PagePicture extends StatelessWidget {
  const PagePicture({super.key, required this.verseId, required this.child});
  final String verseId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final asset = PictureCard.assetFor(verseId);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (ScreenShape.of(context) == ScreenShape.sideways && asset != null)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 0,
            child: BleedWindow(asset: asset),
          ),
      ],
    );
  }
}
