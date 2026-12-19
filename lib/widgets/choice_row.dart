import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// One choice in a [ChoiceRow].
class Choice<T> {
  const Choice(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// A set of chips where one is selected. Unlike a segmented button it wraps
/// onto a second line when the labels are long (Bengali, big phone text),
/// so no label is ever clipped. Used for every one-of-a-few setting.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  final List<Choice<T>> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final c in choices)
        ChoiceChip(
          avatar: c.icon == null
              ? null
              : Icon(
                  c.icon,
                  size: 18,
                  color: c.value == selected ? Palette.ground : Palette.muted,
                ),
          label: Text(
            c.label,
            style: TextStyle(
              fontSize: 16,
              color: c.value == selected ? Palette.ground : Palette.text,
            ),
          ),
          selected: c.value == selected,
          showCheckmark: false,
          selectedColor: Palette.teal,
          backgroundColor: Palette.surface,
          side: BorderSide(color: Palette.outline),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          onSelected: (_) => onChanged(c.value),
        ),
    ],
  );
}
