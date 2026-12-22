import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A short titled paragraph, as on "About the texts" and "Privacy policy".
class InfoSection extends StatelessWidget {
  const InfoSection(this.title, this.body, {super.key});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Palette.saffron,
          ),
        ),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(fontSize: 16, height: 1.45)),
      ],
    ),
  );
}
