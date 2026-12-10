import 'package:flutter/services.dart';

/// Phone checks for Listen, answered by MainActivity.kt (no extra libraries).
class DeviceChecks {
  const DeviceChecks();
  static const _channel = MethodChannel('in.shashwat.gita/device');

  /// Media volume from 0 to 1. 1 when the phone can't say (tests, errors),
  /// so the low-volume note never shows by mistake.
  Future<double> mediaVolume() async {
    try {
      return (await _channel.invokeMethod<double>('mediaVolume')) ?? 1;
    } catch (_) {
      return 1;
    }
  }

  /// True on Wi-Fi or another unmetered network.
  Future<bool> unmetered() async {
    try {
      return (await _channel.invokeMethod<bool>('unmetered')) ?? false;
    } catch (_) {
      return false;
    }
  }
}
