import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/scope.dart';

/// Pinch with two fingers to change the reading text size (D38), next to
/// the A+ button. It moves through the same steps as the button (1× to
/// 1.75×) and stops at either end instead of wrapping, so the button's
/// level always matches. One finger still swipes and scrolls as before.
class PinchTextSize extends StatelessWidget {
  const PinchTextSize({super.key, required this.child});

  final Widget child;

  /// How far the fingers must spread (or close) for one step.
  static const stepRatio = 1.25;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.state(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        PinchRecognizer: GestureRecognizerFactoryWithHandlers<PinchRecognizer>(
          PinchRecognizer.new,
          (r) => r.onStep = (delta) {
            if (state.stepTextSize(delta)) HapticFeedback.selectionClick();
          },
        ),
      },
      child: child,
    );
  }
}

/// Wins the gesture only when two fingers move apart or together, so a
/// one-finger swipe, scroll or tap is never taken away from the page.
class PinchRecognizer extends OneSequenceGestureRecognizer {
  PinchRecognizer({super.debugOwner});

  /// +1 each time the fingers spread [PinchTextSize.stepRatio] wider than
  /// at the last step, -1 each time they close by as much.
  ValueChanged<int>? onStep;

  /// Spread change (in logical pixels) before the pinch claims the gesture.
  static const slop = 8.0;

  final Map<int, Offset> _points = {};
  double? _startSpan;
  bool _accepted = false;

  double _span() {
    final p = _points.values.take(2).toList();
    return (p[0] - p[1]).distance;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _points[event.pointer] = event.position;
    if (_points.length == 2) _startSpan = _span();
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _points[event.pointer] = event.position;
      if (_points.length < 2) return;
      final start = _startSpan ??= _span();
      if (start <= 0) return;
      final span = _span();
      if (!_accepted && (span - start).abs() > slop) {
        _accepted = true;
        resolve(GestureDisposition.accepted);
      }
      if (!_accepted) return;
      final ratio = span / start;
      if (ratio >= PinchTextSize.stepRatio) {
        _startSpan = span;
        onStep?.call(1);
      } else if (ratio <= 1 / PinchTextSize.stepRatio) {
        _startSpan = span;
        onStep?.call(-1);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _points.remove(event.pointer);
      if (!_accepted) {
        resolvePointer(event.pointer, GestureDisposition.rejected);
      }
      if (_points.length < 2) _startSpan = null;
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    _points.remove(pointer);
    if (_points.length < 2) _startSpan = null;
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _accepted = false;
    _points.clear();
    _startSpan = null;
  }

  @override
  String get debugDescription => 'pinch';
}
