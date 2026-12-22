import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/l10n_ext.dart';
import 'verse_screen.dart';

/// One feeling and the verses chosen for it.
class Feeling {
  const Feeling(this.key, this.icon, this.verseIds);
  final String key;
  final IconData icon;
  final List<String> verseIds;
}

/// The hard-day list (D23): eight feelings, three verses each, picked by hand.
/// No verse that shames, threatens or dismisses pain when read alone (D88).
/// Draft selection, pending the Sanskrit scholar's review. Static and
/// offline: nothing is typed, tracked or sent.
const feelings = [
  Feeling('anxious', Icons.waves, ['2.47', '2.48', '2.14']),
  Feeling('exam', Icons.edit_note, ['2.50', '6.5', '2.47']),
  Feeling('grieving', Icons.water_drop_outlined, ['2.12', '2.20', '9.18']),
  Feeling('angry', Icons.local_fire_department_outlined, [
    '5.23',
    '6.26',
    '12.13',
  ]),
  Feeling('overwhelmed', Icons.landscape_outlined, ['18.66', '9.22', '2.70']),
  Feeling('lost', Icons.explore_outlined, ['2.7', '18.63', '6.40']),
  Feeling('hurt', Icons.heart_broken_outlined, ['9.22', '5.29', '12.13']),
  Feeling('tired', Icons.bedtime_outlined, ['2.40', '9.26', '6.17']),
];

String feelingLabel(BuildContext context, String key) => switch (key) {
  'anxious' => context.l10n.feelAnxious,
  'grieving' => context.l10n.feelGrieving,
  'angry' => context.l10n.feelAngry,
  'overwhelmed' => context.l10n.feelOverwhelmed,
  'lost' => context.l10n.feelLost,
  'exam' => context.l10n.feelExam,
  'hurt' => context.l10n.feelHurt,
  _ => context.l10n.feelTired,
};

/// The Feelings tab, and the page "Hard day?" on Today opens.
class FeelingsScreen extends StatelessWidget {
  const FeelingsScreen({super.key, this.asPage = false});

  /// True when pushed as its own page (with a back arrow).
  final bool asPage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final library = AppScope.library(context);
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (!asPage) ...[
          Text(
            l10n.navFeelings,
            style: TextStyle(
              fontFamily: titleFont,
              fontFamilyFallback: titleFallback,
              fontSize: 24,
              color: Palette.saffron,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          l10n.feelingsIntro,
          style: TextStyle(fontSize: 16, color: Palette.muted),
        ),
        const SizedBox(height: 14),
        for (final f in feelings)
          Builder(
            builder: (context) {
              final verses = [for (final id in f.verseIds) library.byId(id)]
                  .whereType<Verse>()
                  .toList();
              final label = feelingLabel(context, f.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    minTileHeight: 64,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(f.icon, color: Palette.teal, size: 28),
                    title: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      // A count reads better than bare numbers (D55).
                      l10n.chapterVerses(context.digits(verses.length)),
                      style: TextStyle(fontSize: 14, color: Palette.muted),
                    ),
                    trailing: Icon(Icons.chevron_right, color: Palette.teal),
                    onTap: verses.isEmpty
                        ? null
                        : () => openVerse(
                            context,
                            verses.first,
                            within: verses,
                            title: label,
                          ),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 14),
        // A real crisis needs a person, not a verse. Static text only.
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.helplineTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              // Tap to call in India; elsewhere a free directory of
              // helplines in over 100 countries (D80, review H4).
              if (inIndia()) ...[
                Text(
                  l10n.helplineIndia,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: Palette.text,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final n in teleManas)
                      _HelplineButton(
                        key: ValueKey('call-$n'),
                        icon: Icons.call,
                        label: l10n.callNumber(n),
                        uri: Uri(scheme: 'tel', path: n.replaceAll('-', '')),
                      ),
                  ],
                ),
              ] else ...[
                Text(
                  l10n.helplineWorld,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: Palette.text,
                  ),
                ),
                const SizedBox(height: 10),
                _HelplineButton(
                  key: const ValueKey('find-helpline'),
                  icon: Icons.public,
                  label: l10n.findHelpline,
                  uri: findAHelpline,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.opensHelplineSite,
                  style: TextStyle(fontSize: 14, color: Palette.muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    if (!asPage) return list;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navFeelings)),
      body: list,
    );
  }
}

/// Tele-MANAS (Government of India, PIB release PRID 1866498): 14416 and
/// 1800-891-4416, free, 24 hours.
const teleManas = ['14416', '1800-891-4416'];

/// A free directory of helplines in over 100 countries (ThroughLine).
final findAHelpline = Uri.parse('https://findahelpline.com');

/// The phone is set to India (region IN) or keeps India's clock
/// (UTC+5:30). Tele-MANAS numbers only work in India (review H4).
bool defaultInIndia() {
  final locales = ui.PlatformDispatcher.instance.locales;
  if (locales.any((l) => l.countryCode == 'IN')) return true;
  final offset = DateTime.now().timeZoneOffset;
  return offset == const Duration(hours: 5, minutes: 30);
}

/// Swapped in tests to check both helpline layouts.
@visibleForTesting
bool Function() inIndia = defaultInIndia;

class _HelplineButton extends StatelessWidget {
  const _HelplineButton({
    super.key,
    required this.icon,
    required this.label,
    required this.uri,
  });
  final IconData icon;
  final String label;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.teal,
        side: BorderSide(color: Palette.teal),
        minimumSize: const Size(48, 48),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
