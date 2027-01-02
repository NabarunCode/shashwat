import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../home_widget/home_widget.dart';
import '../state/scope.dart';
import '../theme.dart';
import 'l10n_ext.dart';

/// Settings, under the daily reminder: put today's verse on the home screen
/// (D120). "Add" opens the phone's own box; once the widget is there, a tick
/// takes the button's place. No row where the phone cannot add it this way.
class HomeWidgetSettings extends StatelessWidget {
  const HomeWidgetSettings({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: HomeWidget.status,
    builder: (context, status, _) {
      if (!status.canAdd) return const SizedBox.shrink();
      final l10n = context.l10n;
      // One stop for a screen reader: what it is, then the button (D116).
      return MergeSemantics(
        child: ListTile(
          key: const ValueKey('home-widget'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.homeWidgetTitle),
          subtitle: Text(
            l10n.homeWidgetHint,
            style: TextStyle(color: Palette.muted),
          ),
          trailing: status.count > 0
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check, size: 20, color: Palette.teal),
                    const SizedBox(width: 4),
                    Text(
                      l10n.homeWidgetAdded,
                      style: TextStyle(fontSize: 15, color: Palette.teal),
                    ),
                  ],
                )
              : OutlinedButton(
                  key: const ValueKey('home-widget-add'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    backgroundColor: Palette.surface,
                    textStyle: TextStyle(
                      fontFamily: bodyFontOf(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                    side: BorderSide(color: Palette.outline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () =>
                      unawaited(HomeWidget.add(AppScope.state(context))),
                  child: Text(l10n.homeWidgetAdd),
                ),
        ),
      );
    },
  );
}
