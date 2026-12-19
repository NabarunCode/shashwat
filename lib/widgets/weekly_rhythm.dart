import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'l10n_ext.dart';

/// "This week": 7 day pills, 5 of 7 keeps the week. Never resets, never
/// scolds: missed days are simply empty.
class WeeklyRhythm extends StatelessWidget {
  const WeeklyRhythm({
    super.key,
    required this.days,
    required this.todayIndex,
    this.startWeekday = DateTime.monday,
  });

  final List<bool> days;
  final int todayIndex;

  /// Weekday of the first pill (DateTime.monday ... DateTime.sunday).
  final int startWeekday;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = days.where((d) => d).length;
    final left = (5 - done).clamp(0, 5);
    // MaterialLocalizations lists weekdays from Sunday (index 0).
    final narrow = MaterialLocalizations.of(context).narrowWeekdays;
    final labels = [for (var i = 0; i < 7; i++) narrow[(startWeekday + i) % 7]];
    final spoken = [
      for (var i = 0; i < 7; i++)
        days[i] ? l10n.weekDayKept(labels[i]) : l10n.weekDayOpen(labels[i]),
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.thisWeek,
          style: TextStyle(fontSize: 14, color: Palette.muted),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: spoken,
          excludeSemantics: true,
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      children: [
                        // One line always, even for two-letter Bengali days.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              color: Palette.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _Pill(
                          filled: days[i],
                          future: i >= todayIndex && !days[i],
                          today: i == todayIndex,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: l10n.rhythmDays(context.digits(done.clamp(0, 5))),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Palette.saffron,
                ),
              ),
              const TextSpan(text: ' '),
              TextSpan(text: l10n.rhythmNeed(left, context.digits(left))),
            ],
          ),
          style: const TextStyle(fontSize: 15, height: 1.3),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.filled,
    required this.future,
    required this.today,
  });
  final bool filled, future, today;

  @override
  Widget build(BuildContext context) => Container(
    height: 18,
    decoration: BoxDecoration(
      color: filled ? Palette.teal : (future ? null : Palette.outline),
      borderRadius: BorderRadius.circular(9),
      border: future
          ? Border.all(
              color: today ? Palette.teal : Palette.outline,
              width: 1.5,
            )
          : null,
    ),
  );
}
