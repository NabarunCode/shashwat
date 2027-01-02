import 'dart:ui' as ui;

/// The phone is set to India (region IN) or keeps India's clock
/// (UTC+5:30). Tele-MANAS numbers only work in India (review H4), and India's
/// two national days are greeted only there (D118).
bool defaultInIndia() {
  final locales = ui.PlatformDispatcher.instance.locales;
  if (locales.any((l) => l.countryCode == 'IN')) return true;
  final offset = DateTime.now().timeZoneOffset;
  return offset == const Duration(hours: 5, minutes: 30);
}

/// Swapped in tests to check both sides.
bool Function() inIndia = defaultInIndia;
