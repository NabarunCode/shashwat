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

/// Full view's bar on a tablet held sideways (D109): the same three places
/// down the left side, so the page keeps the tablet's height.
class FullSideBar extends StatelessWidget {
  const FullSideBar({super.key, this.closesRoute = false});

  /// As on [FullNavBar].
  final bool closesRoute;

  static const width = 88.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = NavigationBarTheme.of(context);
    const on = {WidgetState.selected};
    return ValueListenableBuilder<int>(
      valueListenable: fullTab,
      // Its labels grow with the phone's text size as the bottom bar's do.
      builder: (context, tab, _) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: NavigationRail(
          key: const ValueKey('full-side'),
          backgroundColor: Palette.navBar,
          minWidth: width,
          groupAlignment: -0.75,
          labelType: NavigationRailLabelType.all,
          useIndicator: false,
          selectedIconTheme: style.iconTheme?.resolve(on),
          unselectedIconTheme: style.iconTheme?.resolve({}),
          selectedLabelTextStyle: style.labelTextStyle?.resolve(on),
          unselectedLabelTextStyle: style.labelTextStyle?.resolve({}),
          selectedIndex: tab,
          onDestinationSelected: (i) {
            fullTab.value = i;
            if (closesRoute) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          },
          destinations: [
            for (final (icon, label) in [
              (Icons.wb_sunny_outlined, l10n.navToday),
              (Icons.menu_book_outlined, l10n.navRead),
              (Icons.favorite_border, l10n.navFeelings),
            ])
              NavigationRailDestination(
                padding: const EdgeInsets.symmetric(vertical: 10),
                icon: Icon(icon),
                label: Text(label, textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }
}
