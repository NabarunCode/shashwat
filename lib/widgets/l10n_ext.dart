import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// "2.58", or "1.4 to 1.6" for a group read together.
  String verseLabel(List<Verse> group) => group.length == 1
      ? digits(group.first.id)
      : l10n.verseRange(digits(group.first.id), digits(group.last.id));

  /// Writes digits the way the current language does: Bengali digits in
  /// Bengali (২.৫৮), Western digits otherwise.
  String digits(Object value) {
    final s = value.toString();
    if (Localizations.localeOf(this).languageCode != 'bn') return s;
    const bn = '০১২৩৪৫৬৭৮৯';
    return s.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => bn[int.parse(m.group(0)!)],
    );
  }
}
