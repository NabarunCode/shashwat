import 'package:flutter/foundation.dart';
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

  /// Whether the next pause of the phone's player keeps Android's protection
  /// (its foreground service); see KeepPlayer.kt (D97).
  Future<void> keepProtected(bool keep) async {
    try {
      await _channel.invokeMethod<void>('keepProtected', keep);
    } catch (e) {
      debugPrint('player protection not changed: $e');
    }
  }

  /// Keeps the screen on, or lets it go dark as the phone is set to (D120).
  Future<void> keepScreenOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', on);
    } catch (e) {
      debugPrint('screen not kept on: $e');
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
