import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'l10n_ext.dart';

/// Full view's tab (Today, Read, Feelings). Shared, so a verse screen opened
/// from any tab shows the same bar and a tap there lands on that tab.
final fullTab = ValueNotifier<int>(0);

/// Full view's bottom bar (D23). On the home screen it switches tabs; on a
/// verse screen (D52) it also closes the verse and lands on the tab, so
/// Full view keeps its bar on every screen, as Simple keeps Chapters.
class FullNavBar extends StatelessWidget {
  const FullNavBar({super.key, this.closesRoute = false});

  /// True on a pushed screen: a tap returns to the home screen first.
  final bool closesRoute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<int>(
      valueListenable: fullTab,
      builder: (context, tab, _) => DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: NavigationBar(
          key: const ValueKey('full-nav'),
          selectedIndex: tab,
          onDestinationSelected: (i) {
            fullTab.value = i;
            if (closesRoute) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.wb_sunny_outlined),
              label: l10n.navToday,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              label: l10n.navRead,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border),
              label: l10n.navFeelings,
            ),
          ],
        ),
      ),
    );
  }
}
