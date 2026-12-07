import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'models.dart';

/// All verses and chapters, loaded once from a bundled JSON asset.
class VerseLibrary {
  VerseLibrary({
    required List<Verse> verses,
    required this.chapters,
    this.sources = const [],
    this.isSample = false,
  }) : verses = List.unmodifiable(
         [...verses]..sort((a, b) => a.order.compareTo(b.order)),
       ) {
    for (var i = 0; i < this.verses.length; i++) {
      _index[this.verses[i].id] = i;
    }
  }

  /// The real dataset, once it is copied in from data/gita.json.
  static const datasetAsset = 'assets/data/gita.json';

  /// A small sample, used until the real dataset is bundled.
  static const sampleAsset = 'assets/data/verses.sample.json';

  final List<Verse> verses;
  final List<Chapter> chapters;
  final List<SourceNote> sources;
  final bool isSample;
  final Map<String, int> _index = {};

  static Future<VerseLibrary> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    try {
      return parse(await b.loadString(datasetAsset));
    } catch (_) {
      return parse(await b.loadString(sampleAsset), isSample: true);
    }
  }

  static VerseLibrary parse(String json, {bool isSample = false}) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    final version = j['schema_version'];
    if (version != 1) {
      throw FormatException('Unsupported verse schema_version: $version');
    }
    return VerseLibrary(
      verses: [
        for (final v in j['verses'] as List)
          Verse.fromJson(v as Map<String, dynamic>),
      ],
      chapters: [
        for (final c in (j['chapters'] as List? ?? const []))
          Chapter.fromJson(c as Map<String, dynamic>),
      ]..sort((a, b) => a.number.compareTo(b.number)),
      sources: [
        for (final s in (j['sources'] as List? ?? const []))
          SourceNote.fromJson(s as Map<String, dynamic>),
      ],
      isSample: isSample,
    );
  }

  SourceNote? source(String? id) {
    if (id == null) return null;
    for (final s in sources) {
      if (s.id == id) return s;
    }
    return null;
  }

  int indexOf(String id) => _index[id] ?? -1;
  Verse? byId(String id) {
    final i = _index[id];
    return i == null ? null : verses[i];
  }

  Verse? previous(Verse v) {
    final i = indexOf(v.id);
    return i > 0 ? verses[i - 1] : null;
  }

  Verse? next(Verse v) {
    final i = indexOf(v.id);
    return i >= 0 && i < verses.length - 1 ? verses[i + 1] : null;
  }

  Chapter? chapter(int number) {
    for (final c in chapters) {
      if (c.number == number) return c;
    }
    return null;
  }

  List<Verse> inChapter(int number) =>
      verses.where((v) => v.chapter == number).toList();

  /// [v] and the verses read with it, in order ([v] alone if ungrouped).
  List<Verse> groupOf(Verse v) {
    if (!v.isGrouped) return [v];
    final lo = _parseOrder(v.groupStart), hi = _parseOrder(v.groupEnd);
    if (lo == null || hi == null) return [v];
    final g = verses.where((x) => x.order >= lo && x.order <= hi).toList();
    return g.isEmpty ? [v] : g;
  }

  /// The group (or single verse) before [v]'s group.
  List<Verse>? previousGroup(Verse v) {
    final p = previous(groupOf(v).first);
    return p == null ? null : groupOf(p);
  }

  /// The group (or single verse) after [v]'s group.
  List<Verse>? nextGroup(Verse v) {
    final n = next(groupOf(v).last);
    return n == null ? null : groupOf(n);
  }

  /// The verses of [v]'s passage that are in the library.
  List<Verse> passageOf(Verse v) {
    final s = v.passageStart == null ? null : byId(v.passageStart!);
    final e = v.passageEnd == null ? null : byId(v.passageEnd!);
    final lo = s?.order ?? _parseOrder(v.passageStart);
    final hi = e?.order ?? _parseOrder(v.passageEnd);
    if (lo == null || hi == null) return [v];
    return verses.where((x) => x.order >= lo && x.order <= hi).toList();
  }

  /// Today's verse. Placeholder rule until reading paths exist: walk through
  /// the Wisdom-path verses (else all standard verses) one a day, counted
  /// from the first launch.
  Verse today(DateTime now, DateTime firstLaunch) {
    final days = DateTime(now.year, now.month, now.day)
        .difference(
          DateTime(firstLaunch.year, firstLaunch.month, firstLaunch.day),
        )
        .inDays;
    // Never start in the middle of a group.
    final standard = verses
        .where((v) => !v.extra && (!v.isGrouped || v.groupStart == v.id))
        .toList();
    // Prefer verses on the Wisdom path when the data marks them.
    final wisdom = standard.where((v) => v.wisdom == true).toList();
    final list = wisdom.isNotEmpty
        ? wisdom
        : (standard.isEmpty ? verses : standard);
    return list[days.abs() % list.length];
  }

  static int? _parseOrder(String? id) {
    if (id == null) return null;
    final parts = id.split('-').first.split('.');
    if (parts.length != 2) return null;
    final c = int.tryParse(parts[0]);
    final n = int.tryParse(parts[1]);
    return c == null || n == null ? null : c * 1000 + n;
  }
}
