import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/l10n_ext.dart';

/// Placeholder for tabs that later builds will fill (Listen, Cards, Feelings).
class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key, required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Palette.teal),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.comingSoon,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: Palette.muted),
          ),
        ],
      ),
    ),
  );
}
