// Full-bleed pictures (D63): never pixelated, text always readable.
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/bleed.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('the sharp picture is never enlarged past 1.5x (D63)', () {
    // dpr, width and slot bottom (dp) of real screens: small, FHD+, 1440 px
    // Galaxy Ultra, 7 and 10 inch tablets, a 2560 px wide tablet.
    const screens = [
      (2.0, 360.0, 330.0),
      (2.625, 411.0, 380.0),
      (3.5, 411.0, 380.0),
      (2.0, 600.0, 420.0),
      (2.0, 800.0, 470.0),
      (3.2, 800.0, 470.0),
    ];
    for (final (dpr, w, needed) in screens) {
      for (final (iw, ih) in [(1408, 704)]) {
        final band = Bleed.band(
          pageWidth: w,
          needed: needed,
          imageW: iw,
          imageH: ih,
          dpr: dpr,
        );
        expect(
          Bleed.upscale(band, iw, ih, dpr),
          lessThanOrEqualTo(Bleed.maxUpscale + 1e-9),
          reason: '${w}dp at ${dpr}x',
        );
      }
    }
    expect(Bleed.maxUpscale, 1.5);
  });

  test('text over the picture keeps its contrast (D63)', () {
    for (final dark in [true, false]) {
      Palette.isDark = dark;
      final ground = Palette.ground;
      final texts = {
        'saffron': Palette.saffron,
        'teal': Palette.teal,
        'text': Palette.text,
        'muted': Palette.muted,
        'sanskrit': Palette.sanskrit,
      };
      for (final (what, alpha) in [
        ('scrim', Bleed.scrimAlpha(dark)),
        ('card', Bleed.cardAlpha(dark)),
      ]) {
        // Worst case: the picture pixel under the text is pure black or
        // pure white.
        for (final worst in [
          const Color(0xFF000000),
          const Color(0xFFFFFFFF),
        ]) {
          final bg = Color.alphaBlend(ground.withValues(alpha: alpha), worst);
          texts.forEach((name, c) {
            final want = math.min(4.5, _contrast(c, ground));
            expect(
              _contrast(c, bg),
              greaterThanOrEqualTo(want),
              reason: '${dark ? 'dark' : 'light'} $name on $what over $worst',
            );
          });
        }
      }
    }
    Palette.isDark = true;
  });
}
