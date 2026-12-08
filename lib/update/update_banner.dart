import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/l10n_ext.dart';

/// Asks Google Play whether a newer version of the app is waiting.
///
/// Play build only. The app sends nothing about the person: Play answers
/// from the store app on the phone. Offline or outside Play (an APK from
/// GitHub, a future F-Droid build) the check simply finds nothing.
abstract class UpdateService {
  /// True when a newer version can be downloaded in the background.
  Future<bool> updateAvailable();

  /// True when an update was already downloaded and only needs a restart.
  Future<bool> updateDownloaded();

  /// Starts the background download (Play shows its own short prompt) and
  /// completes when the download has finished. Returns false if declined.
  Future<bool> download();

  /// Installs the downloaded update; the app restarts.
  Future<void> install();

  /// Google Play on Android release builds; nothing elsewhere.
  static UpdateService? forPlatform() =>
      !kIsWeb && kReleaseMode && Platform.isAndroid
      ? PlayUpdateService()
      : null;
}

class PlayUpdateService implements UpdateService {
  @override
  Future<bool> updateAvailable() async {
    final info = await InAppUpdate.checkForUpdate();
    return info.updateAvailability == UpdateAvailability.updateAvailable &&
        info.flexibleUpdateAllowed;
  }

  @override
  Future<bool> updateDownloaded() async {
    final info = await InAppUpdate.checkForUpdate();
    return info.installStatus == InstallStatus.downloaded;
  }

  @override
  Future<bool> download() async {
    final done = InAppUpdate.installUpdateListener.firstWhere(
      (s) =>
          s == InstallStatus.downloaded ||
          s == InstallStatus.failed ||
          s == InstallStatus.canceled,
    );
    final result = await InAppUpdate.startFlexibleUpdate();
    if (result != AppUpdateResult.success) return false;
    return await done == InstallStatus.downloaded;
  }

  @override
  Future<void> install() => InAppUpdate.completeFlexibleUpdate();
}

enum _Stage { none, available, downloading, ready }

/// A slim bar above every screen that says a new version is ready. It never
/// blocks reading: Later hides it until the next launch.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key, required this.service, required this.child});

  final UpdateService? service;
  final Widget child;

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  _Stage _stage = _Stage.none;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  Future<void> _check() async {
    final s = widget.service;
    if (s == null) return;
    try {
      if (await s.updateDownloaded()) {
        _set(_Stage.ready);
      } else if (await s.updateAvailable()) {
        _set(_Stage.available);
      }
    } catch (_) {
      // Not installed from Play, offline, or Play unavailable: say nothing.
    }
  }

  void _set(_Stage s) {
    if (mounted) setState(() => _stage = s);
  }

  Future<void> _update() async {
    _set(_Stage.downloading);
    try {
      _set(await widget.service!.download() ? _Stage.ready : _Stage.none);
    } catch (_) {
      _set(_Stage.none);
    }
  }

  Future<void> _restart() async {
    try {
      await widget.service!.install();
    } catch (_) {
      _set(_Stage.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _Stage.none) return widget.child;
    final l10n = context.l10n;
    final (text, action, onTap) = switch (_stage) {
      _Stage.available => (l10n.updateAvailable, l10n.updateNow, _update),
      _Stage.downloading => (l10n.updateDownloading, null, null),
      _ => (l10n.updateReady, l10n.updateRestart, _restart),
    };
    final top = MediaQuery.paddingOf(context).top;
    return Column(
      children: [
        Material(
          color: Palette.surface,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, top + 6, 8, 6),
            child: Row(
              children: [
                Icon(Icons.system_update, size: 20, color: Palette.saffron),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(fontSize: 15, color: Palette.text),
                  ),
                ),
                if (_stage == _Stage.available)
                  TextButton(
                    onPressed: () => _set(_Stage.none),
                    child: Text(l10n.updateLater),
                  ),
                if (action != null)
                  TextButton(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.saffron,
                    ),
                    child: Text(
                      action,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          // The bar already covers the status bar area.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
