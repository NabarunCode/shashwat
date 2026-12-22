import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import 'l10n_ext.dart';

/// The app's address for corrections and privacy questions.
const appEmail = 'shashwatgitaapp@gmail.com';

/// Addresses that become tappable links wherever a section names them.
final _links = <String, Uri>{
  appEmail: Uri(scheme: 'mailto', path: appEmail),
  'findahelpline.com': Uri.parse('https://findahelpline.com'),
};

/// Opens the mail app or the browser; false when the phone has none.
Future<bool> _open(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// Swapped in tests, which have no mail app.
@visibleForTesting
Future<bool> Function(Uri uri) openInfoLink = _open;

/// A short titled paragraph, as on "About the texts" and "Privacy policy".
/// Email and web addresses in it are links (teal, underlined, D89).
class InfoSection extends StatefulWidget {
  const InfoSection(this.title, this.body, {super.key});
  final String title;
  final String body;

  @override
  State<InfoSection> createState() => _InfoSectionState();
}

class _InfoSectionState extends State<InfoSection> {
  late final Map<String, TapGestureRecognizer> _taps = {
    for (final address in _links.keys)
      address: TapGestureRecognizer()..onTap = () => _tap(address),
  };

  @override
  void dispose() {
    for (final t in _taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  /// No mail app or browser: the address is copied, so a tap always helps.
  Future<void> _tap(String address) async {
    if (await openInfoLink(_links[address]!)) return;
    await Clipboard.setData(ClipboardData(text: address));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.addressCopied)));
  }

  List<InlineSpan> _spans() {
    final out = <InlineSpan>[];
    widget.body.splitMapJoin(
      RegExp(_links.keys.map(RegExp.escape).join('|')),
      onMatch: (m) {
        out.add(
          TextSpan(
            text: m[0],
            recognizer: _taps[m[0]],
            style: TextStyle(
              color: Palette.teal,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: Palette.teal,
            ),
          ),
        );
        return '';
      },
      onNonMatch: (s) {
        if (s.isNotEmpty) out.add(TextSpan(text: s));
        return '';
      },
    );
    return out;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Palette.saffron,
          ),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(children: _spans()),
          style: const TextStyle(fontSize: 16, height: 1.45),
        ),
      ],
    ),
  );
}
