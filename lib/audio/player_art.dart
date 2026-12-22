import 'dart:io';

import 'package:flutter/services.dart';

import '../data/card_images.dart';
import '../data/mural_images.dart';

/// The verse's own picture for the phone's Listen player (D91). Android
/// reads it from a file, so the bundled picture is copied to the cache the
/// first time a verse plays; nothing happens until someone taps Listen.
class PlayerArt {
  PlayerArt(this.dir, {AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final Directory dir;
  final AssetBundle _bundle;

  /// Copies made by this run of the app. Older ones are written again, so an
  /// app update with new pictures never shows an old one.
  final _done = <String, Uri>{};

  Future<Uri?> fileFor(String verseId) async {
    final asset = cardImageAsset(verseId) ?? muralAsset(verseId);
    if (asset == null) return null;
    final ready = _done[asset];
    if (ready != null) return ready;
    final data = await _bundle.load(asset);
    await dir.create(recursive: true);
    final file = File('${dir.path}/${asset.split('/').last}');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return _done[asset] = file.uri;
  }
}
