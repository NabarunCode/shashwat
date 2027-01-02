import 'package:material_ui/material_ui.dart';

import '../reminder/reminder.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Settings: daily reminder (D59). One switch, one time row, one plain line
/// on how it backs off. Turning it on asks for notification permission
/// (Android 13 and newer); if the phone says no, the switch stays off and
/// one line says where to turn notifications on.
class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key});

  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings> {
  bool _blocked = false;

  Future<void> _toggle(bool on) async {
    final state = AppScope.state(context);
    if (!on) {
      state.reminderOn = false;
      return;
    }
    final allowed =
        await ReminderController.instance?.platform.requestPermission() ??
        false;
    if (!mounted) return;
    setState(() => _blocked = !allowed);
    if (allowed) state.reminderOn = true;
  }

  Future<void> _pickTime() async {
    final state = AppScope.state(context);
    final m = state.reminderMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (picked != null) {
      state.reminderMinutes = picked.hour * 60 + picked.minute;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = AppScope.state(context);
    final lang = AppScope.language(context);
    final on = state.reminderOn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reminderLabel,
          style: TextStyle(fontSize: 15, color: Palette.muted),
        ),
        SwitchListTile(
          key: const ValueKey('reminder-switch'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.reminderSwitch),
          subtitle: Text(
            l10n.reminderHint,
            style: TextStyle(color: Palette.muted),
          ),
          value: on,
          onChanged: _toggle,
        ),
        if (_blocked && !on)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.reminderBlocked,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: Palette.saffron,
              ),
            ),
          ),
        if (on) ...[
          ListTile(
            key: const ValueKey('reminder-time'),
            contentPadding: EdgeInsets.zero,
            minTileHeight: 56,
            leading: Icon(Icons.schedule, color: Palette.teal),
            title: Text(
              l10n.reminderTime,
              style: const TextStyle(fontSize: 16),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  reminderTimeLabel(state.reminderMinutes, lang),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Palette.teal,
                  ),
                ),
                Icon(Icons.chevron_right, color: Palette.teal),
              ],
            ),
            onTap: _pickTime,
          ),
          Text(
            l10n.reminderRule,
            style: TextStyle(fontSize: 14, height: 1.35, color: Palette.muted),
          ),
          // Keeps the home screen row below (D122) apart from this line.
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
