import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/card_images.dart';
import '../data/models.dart';
import '../data/mural_images.dart';
import '../l10n/app_localizations.dart';

/// Share a verse as a picture (D60, D69): a tall 9:16 picture, 1080 x 1920
/// px, so it fills the phone when someone taps it open in a chat. The
/// verse's own picture (card or chapter mural) runs edge to edge across the
/// top and melts into the night colour, like the app's full-bleed pictures
/// (D63); below it the Plain meaning in the reader's language, the Sanskrit
/// in the reader's script. The diya and "Shashwat" sit beside the verse
/// number, so an app that trims the tall picture keeps them (D110). Long
/// groups step down in size (see [steps]) and only grow taller than 9:16
/// when even the smallest step does not fit. Always dark, whatever the app theme, so it looks
/// the same in every chat.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.title,
    required this.meaning,
    required this.sanskrit,
    required this.picture,
    required this.appName,
    required this.bengali,
  });

  final String title, meaning, appName;
  final String? sanskrit, picture;
  final bool bengali;

  /// Logical size; painted at 2x, so 1080 x 1920 px.
  static const width = 540.0;
  static const height = 960.0;

  /// The picture band at its tallest. At 2x a 1024 px chapter mural is
  /// shown at 1.48x and a 1408 px card at 1.08x, inside the 1.5x cap of D63.
  static const pictureHeight = 380.0;

  static const night = Color(0xFF071C1F);

  /// Steps tried in order until the text fits 9:16: meaning size, Sanskrit
  /// size, picture band height. The last step never goes below a meaning
  /// of 21 (about 16 dp when the picture is opened on a phone); a group
  /// that still does not fit makes the card taller instead.
  static const steps = [
    (36.0, 19.0, pictureHeight),
    (33.0, 18.0, pictureHeight),
    (29.0, 17.0, pictureHeight),
    (26.0, 16.0, pictureHeight),
    (26.0, 16.0, 300.0),
    (23.0, 15.0, 300.0),
    (21.0, 14.0, 270.0),
  ];

  static const _sidePad = 34.0;

  String get _body => bengali ? 'HindSiliguri' : 'Hind';

  TextStyle _style(
    double size,
    Color color, {
    FontWeight? weight,
    double height = 1.36,
    String? family,
  }) => TextStyle(
    fontFamily: family ?? _body,
    fontFamilyFallback: const ['HindSiliguri', 'Hind', 'Gotu'],
    fontSize: size,
    height: height,
    fontWeight: weight,
    color: color,
  );

  TextStyle _meaningStyle(double size) =>
      _style(size, const Color(0xFFFFFFFF), weight: FontWeight.w600);

  TextStyle _sanskritStyle(double size) =>
      _style(size, const Color(0xFF9FBDBC), height: 1.65, family: 'Gotu');

  static double _measure(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width - 2 * _sidePad);
    final h = painter.height;
    painter.dispose();
    return h;
  }

  /// The first step whose text fits the 9:16 frame.
  (double, double, double) get step {
    for (final s in steps) {
      final (meaningSize, sanskritSize, band) = s;
      var text = 30.0 + 10 + _measure(meaning, _meaningStyle(meaningSize));
      if (sanskrit != null) {
        text += 22 + _measure(sanskrit!, _sanskritStyle(sanskritSize));
      }
      // Top 4 + bottom 30 padding.
      final needed = (picture == null ? 72 : band) + 4 + text + 30;
      if (needed <= height) return s;
    }
    return steps.last;
  }

  @override
  Widget build(BuildContext context) {
    final (meaningSize, sanskritSize, band) = step;
    return SizedBox(
      width: width,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: IntrinsicHeight(
          child: ColoredBox(
            color: night,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: picture == null ? 72 : band,
                  child: picture == null
                      ? null
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              picture!,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, -0.1),
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x00071C1F),
                                    Color(0x00071C1F),
                                    Color(0xB3071C1F),
                                    night,
                                  ],
                                  stops: [0, 0.6, 0.85, 1],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      _sidePad,
                      4,
                      _sidePad,
                      30,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: _style(
                                  21,
                                  const Color(0xFFF5A83A),
                                  weight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                'assets/share/diya.png',
                                width: 30,
                                height: 30,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              appName,
                              style: _style(
                                16,
                                const Color(0xFF63C6CB),
                                weight: FontWeight.w700,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(meaning, style: _meaningStyle(meaningSize)),
                        if (sanskrit != null) ...[
                          const SizedBox(height: 22),
                          Text(sanskrit!, style: _sanskritStyle(sanskritSize)),
                        ],
                        const Spacer(flex: 2),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds the share card for [group] (one verse, or a group read together)
/// in [lang].
ShareCard shareCardFor(List<Verse> group, ContentLanguage lang) {
  final l10n = lookupAppLocalizations(Locale(lang.name));
  final bn = lang == ContentLanguage.bn;
  String digits(String s) => bn
      ? s.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m.group(0)!)],
        )
      : s;
  final first = group.first;
  final id = group.length == 1
      ? digits(first.id)
      : l10n.verseRange(digits(first.id), digits(group.last.id));
  String meaningOf(Verse v) =>
      v.translations[lang.name]?['plain'] ??
      v.translations['en']?['plain'] ??
      '';
  final sanskrit = [for (final v in group) ?v.sanskritFor(lang)].join('\n');
  return ShareCard(
    title: l10n.shareTitle(id),
    meaning: group.map(meaningOf).where((m) => m.isNotEmpty).join(' '),
    sanskrit: sanskrit.isEmpty ? null : sanskrit,
    picture: cardImageAsset(first.id) ?? muralAsset(first.id),
    appName: l10n.appName,
    bengali: bn,
  );
}

/// The app's page on Google Play, sent with a shared picture (D110). Plain:
/// no referrer or campaign tag, because we do not track (the promise).
const playStoreLink =
    'https://play.google.com/store/apps/details?id=in.shashwat.gita';

/// The message sent with [card]: the verse, then where to read it.
String shareCaption(ShareCard card, ContentLanguage lang) {
  final l10n = lookupAppLocalizations(Locale(lang.name));
  return '${card.title}\n${l10n.shareAppLine}\n$playStoreLink';
}

/// Paints [card] off screen into PNG bytes at 2x (1080 x 1920 px, taller
/// only for a group too long to fit).
Future<Uint8List> renderShareCard(BuildContext context, ShareCard card) async {
  final view = View.of(context);
  // Pictures must be decoded before the one off-screen frame is painted.
  await Future.wait([
    if (card.picture != null) precacheImage(AssetImage(card.picture!), context),
    precacheImage(const AssetImage('assets/share/diya.png'), context),
  ]);
  final boundary = RenderRepaintBoundary();
  final renderView = RenderView(
    view: view,
    child: RenderPositionedBox(alignment: Alignment.topLeft, child: boundary),
    configuration: const ViewConfiguration(
      logicalConstraints: BoxConstraints(
        maxWidth: ShareCard.width,
        maxHeight: 6000,
      ),
    ),
  );
  final pipeline = PipelineOwner()..rootNode = renderView;
  renderView.prepareInitialFrame();
  final build = BuildOwner(focusManager: FocusManager());
  final root = RenderObjectToWidgetAdapter<RenderBox>(
    container: boundary,
    child: MediaQuery(
      data: const MediaQueryData(),
      child: Directionality(textDirection: TextDirection.ltr, child: card),
    ),
  ).attachToRenderTree(build);
  // Twice: the decoded pictures arrive from the cache during the first
  // build and mark their widgets for one more.
  build
    ..buildScope(root)
    ..buildScope(root)
    ..finalizeTree();
  pipeline
    ..flushLayout()
    ..flushCompositingBits()
    ..flushPaint();
  final image = await boundary.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Sends PNG bytes to the phone's share sheet. Swapped in tests.
typedef ShareSender = Future<void> Function(Uint8List png, String caption);

Future<void> sharePng(Uint8List png, String caption) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/shashwat-verse.png');
  await file.writeAsBytes(png, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      text: caption,
    ),
  );
}
