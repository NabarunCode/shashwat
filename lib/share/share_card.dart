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

/// Share a verse as a picture (D57): the verse's own picture (card or
/// chapter mural), the Plain meaning in the reader's language, the Sanskrit
/// in the reader's script and a small "Shashwat · Free, no ads" line.
/// 1080 px wide; the height follows the text, so there is no empty band.
/// Always dark, whatever the app theme, so it looks the same in every chat.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.title,
    required this.meaning,
    required this.sanskrit,
    required this.picture,
    required this.appName,
    required this.free,
    required this.bengali,
  });

  final String title, meaning, appName, free;
  final String? sanskrit, picture;
  final bool bengali;

  static const width = 540.0;

  @override
  Widget build(BuildContext context) {
    final body = bengali ? 'HindSiliguri' : 'Hind';
    TextStyle style(double size, Color color, {FontWeight? weight}) =>
        TextStyle(
          fontFamily: body,
          fontFamilyFallback: const ['HindSiliguri', 'Hind', 'Gotu'],
          fontSize: size,
          height: 1.4,
          fontWeight: weight,
          color: color,
        );
    return SizedBox(
      width: width,
      child: ColoredBox(
        color: const Color(0xFF071C1F),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (picture != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: Image.asset(picture!, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 22),
              ],
              Text(
                title,
                style: style(
                  22,
                  const Color(0xFFF5A83A),
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                meaning,
                style: style(
                  27,
                  const Color(0xFFFFFFFF),
                  weight: FontWeight.w600,
                ),
              ),
              if (sanskrit != null) ...[
                const SizedBox(height: 18),
                Text(
                  sanskrit!,
                  style: style(
                    16,
                    const Color(0xFFC9DCDB),
                  ).copyWith(fontFamily: 'Gotu', height: 1.6),
                ),
              ],
              const SizedBox(height: 24),
              Container(height: 1, color: const Color(0xFF2F5C62)),
              const SizedBox(height: 12),
              Row(
                children: [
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
                    style: style(
                      16,
                      const Color(0xFF63C6CB),
                      weight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(free, style: style(14, const Color(0xFF9DB5B5))),
                ],
              ),
            ],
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
    free: l10n.shareFree,
    bengali: bn,
  );
}

/// Paints [card] off screen into PNG bytes at 2x (1080 px wide).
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
        maxHeight: 4000,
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
