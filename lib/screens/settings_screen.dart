import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../state/app_state.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'about_texts_screen.dart';
import '../widgets/audio_settings.dart';
import '../widgets/choice_row.dart';
import '../widgets/l10n_ext.dart';
import '../widgets/language_picker.dart';
import '../widgets/reminder_settings.dart';
import 'full_home.dart';
import 'read_screen.dart';
import 'simple_home.dart';
import '../widgets/full_nav_bar.dart';

/// Read once; null where the platform has no answer (plain widget tests).
final Future<PackageInfo?> _packageInfo = PackageInfo.fromPlatform()
    .then<PackageInfo?>((i) => i)
    .catchError((Object _) => null);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final library = AppScope.library(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Language first: it changes every other label here (D23).
          const LanguagePicker(showPhoneOption: true),
          const SizedBox(height: 24),
          // Order by how often readers need it (D62): reminder, theme,
          // Listen, then view and path (also on home and Chapters), then
          // Sanskrit display.
          // Daily reminder (D59).
          const ReminderSettings(),
          const SizedBox(height: 24),
          Text(
            l10n.themeLabel,
            style: TextStyle(fontSize: 15, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          ChoiceRow<ThemeChoice>(
            choices: [
              Choice(ThemeChoice.phone, l10n.themePhone),
              Choice(ThemeChoice.dark, l10n.themeDark),
              Choice(ThemeChoice.light, l10n.themeLight),
            ],
            selected: state.themeChoice,
            onChanged: (c) => state.themeChoice = c,
          ),
          const SizedBox(height: 24),
          // Listen (D31, D39): Sanskrit reading, download all, delete.
          const AudioSettings(),
          const SizedBox(height: 24),
          Text(
            l10n.settingsMode,
            style: TextStyle(fontSize: 15, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          ChoiceRow<AppMode>(
            choices: [
              Choice(AppMode.simple, l10n.welcomeSimpleTitle),
              Choice(AppMode.full, l10n.welcomeFullTitle),
            ],
            selected: state.mode ?? AppMode.full,
            onChanged: (m) {
              // The verse on screen comes along (D78).
              if (m == AppMode.simple && state.mode != AppMode.simple) {
                final daily = state.dailyShown;
                if (state.versePages == 0 &&
                    fullTab.value == 0 &&
                    daily != null) {
                  dailyToSimple(state, daily);
                }
              } else if (m == AppMode.full && state.mode == AppMode.simple) {
                simpleToFull(state, AppScope.library(context));
              }
              state.mode = m;
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
          const SizedBox(height: 24),
          Text(
            l10n.pathLabel,
            style: TextStyle(fontSize: 15, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          const ReadingPathSwitch(),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.alwaysFullSanskrit),
            subtitle: Text(
              l10n.alwaysFullSanskritHint,
              style: TextStyle(color: Palette.muted),
            ),
            value: state.fullSanskrit,
            onChanged: (v) => state.fullSanskrit = v,
          ),
          // Simple view never shows the roman line, so no switch there.
          if (state.mode != AppMode.simple)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showRoman),
              subtitle: Text(
                l10n.showRomanHint,
                style: TextStyle(color: Palette.muted),
              ),
              value: state.showRoman,
              onChanged: (v) => state.showRoman = v,
            ),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.revealAll),
              subtitle: Text(
                l10n.revealAllHint,
                style: TextStyle(color: Palette.muted),
              ),
              value: state.revealAll,
              onChanged: (v) => state.revealAll = v,
            ),
          ],
          // Tips (D41) as a switch like the rows above (D48): on while any
          // tip is still to come; turning it on shows them all again.
          SwitchListTile(
            key: const ValueKey('show-tips'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.showTipsAgain),
            subtitle: Text(
              l10n.showTipsAgainHint,
              style: TextStyle(color: Palette.muted),
            ),
            value: state.tipsOn,
            onChanged: (v) => state.tipsOn = v,
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            l10n.promiseLine,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 8),
          ListTile(
            key: const ValueKey('about-texts'),
            contentPadding: EdgeInsets.zero,
            minTileHeight: 56,
            leading: Icon(Icons.info_outline, color: Palette.teal),
            title: Text(
              l10n.aboutTexts,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Palette.teal,
              ),
            ),
            trailing: Icon(Icons.chevron_right, color: Palette.teal),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AboutTextsScreen())),
          ),
          // The version, so readers and testers can tell which build they
          // have (D48).
          FutureBuilder<PackageInfo?>(
            future: _packageInfo,
            builder: (context, snap) {
              final info = snap.data;
              if (info == null) return const SizedBox(height: 16);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    l10n.appVersion(info.version, info.buildNumber),
                    style: TextStyle(fontSize: 15, color: Palette.muted),
                  ),
                ),
              );
            },
          ),
          if (library.isSample)
            Text(
              l10n.sampleNotice,
              style: TextStyle(fontSize: 13, color: Palette.muted),
            ),
        ],
      ),
    );
  }
}
