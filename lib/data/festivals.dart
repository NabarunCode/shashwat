import '../l10n/app_localizations.dart';
import 'region.dart';

/// A day the app greets (D118): a small card above the verse of the day, with
/// a picture, the greeting and a line of the Gita that suits the day.
enum Festival {
  netaji('3.21', indiaOnly: true),
  republic('6.32', indiaOnly: true),
  saraswati('4.38', sentence: 0),
  shivaratri('10.23', sentence: 0),
  holi('10.35', sentence: -1),
  ramnavami('10.31', sentence: 1),
  janmashtami('4.7'),
  durgapuja('10.41'),
  vijaya('18.78'),
  diwali('10.11'),
  gita('18.76');

  const Festival(this.verseId, {this.sentence, this.indiaOnly = false});

  /// The verse the card quotes and opens: an ungrouped one, gentle to read
  /// alone (D88).
  final String verseId;

  /// The one sentence of the Plain meaning the card quotes, counted from 0
  /// (-1 is the last); null quotes all of it.
  final int? sentence;

  /// India's national days are greeted only on phones in India.
  final bool indiaOnly;

  /// 520 x 604, drawn by code or cut from one of our own cards.
  String get art => 'assets/festivals/$name.webp';

  /// What the card quotes from [plain], the verse's Plain meaning.
  String quote(String plain) {
    final at = sentence;
    if (at == null) return plain;
    final all = RegExp(r'[^.।]+[.।]')
        .allMatches(plain)
        .map((m) => m.group(0)!.trim())
        .toList();
    return all.isEmpty ? plain : all[at < 0 ? all.length + at : at];
  }

  String greeting(AppLocalizations l10n) => switch (this) {
    netaji => l10n.greetNetaji,
    republic => l10n.greetRepublicDay,
    saraswati => l10n.greetSaraswatiPuja,
    shivaratri => l10n.greetShivaratri,
    holi => l10n.greetHoli,
    ramnavami => l10n.greetRamNavami,
    janmashtami => l10n.greetJanmashtami,
    durgapuja => l10n.greetDurgaPuja,
    vijaya => l10n.greetVijayaDashami,
    diwali => l10n.greetDiwali,
    gita => l10n.greetGitaJayanti,
  };
}

/// The same date every year.
const _fixedDays = <(int, int), Festival>{
  (1, 23): Festival.netaji,
  (1, 26): Festival.republic,
};

/// Dates that follow the moon, by year * 10000 + month * 100 + day. Worked
/// out for Kolkata and checked against published calendars on 2 Jan 2027
/// (sources in docs/DECISIONS.md, D118). Days on which the calendars
/// disagreed and no reason settled it are left out (Ram Navami 2029): no
/// greeting is better than one on the wrong day. After the last date there
/// is no card; add the next years here.
const _moonDays = <int, Festival>{
  20270211: Festival.saraswati,
  20270306: Festival.shivaratri,
  20270322: Festival.holi,
  20270415: Festival.ramnavami,
  20270825: Festival.janmashtami,
  20271007: Festival.durgapuja,
  20271010: Festival.vijaya,
  20271029: Festival.diwali,
  20271209: Festival.gita,
  20280131: Festival.saraswati,
  20280223: Festival.shivaratri,
  20280311: Festival.holi,
  20280403: Festival.ramnavami,
  20280813: Festival.janmashtami,
  20280926: Festival.durgapuja,
  20280928: Festival.vijaya,
  20281017: Festival.diwali,
  20281127: Festival.gita,
  20290119: Festival.saraswati,
  20290211: Festival.shivaratri,
  20290301: Festival.holi,
  20290901: Festival.janmashtami,
  20291014: Festival.durgapuja,
  20291016: Festival.vijaya,
  20291105: Festival.diwali,
  20291216: Festival.gita,
};

/// The last day in the table, for the test that asks for the next years.
int get lastFestivalDay => _moonDays.keys.last;

/// The festival on the calendar date of [day], or null on every other day.
Festival? festivalOn(DateTime day) {
  final f =
      _moonDays[day.year * 10000 + day.month * 100 + day.day] ??
      _fixedDays[(day.month, day.day)];
  return f == null || (f.indiaOnly && !inIndia()) ? null : f;
}
