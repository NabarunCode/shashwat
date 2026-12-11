import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'daily_verses.dart';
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

  /// The real dataset (data/gita.json, see data/README.md).
  static const datasetAsset = 'data/gita.json';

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

  /// Whether [v] is on the reading path: every verse for the Full reading,
  /// only wisdom verses for the Wisdom path. Verses the data does not mark
  /// stay on both paths.
  static bool onPath(Verse v, {required bool wisdomOnly}) =>
      !wisdomOnly || v.wisdom != false;

  /// The library's verses on the reading path, in order.
  List<Verse> pathVerses({bool wisdomOnly = false}) => wisdomOnly
      ? verses.where((v) => onPath(v, wisdomOnly: true)).toList()
      : verses;

  Verse? previous(Verse v, {bool wisdomOnly = false}) {
    for (var i = indexOf(v.id) - 1; i >= 0; i--) {
      if (onPath(verses[i], wisdomOnly: wisdomOnly)) return verses[i];
    }
    return null;
  }

  Verse? next(Verse v, {bool wisdomOnly = false}) {
    final start = indexOf(v.id);
    if (start < 0) return null;
    for (var i = start + 1; i < verses.length; i++) {
      if (onPath(verses[i], wisdomOnly: wisdomOnly)) return verses[i];
    }
    return null;
  }

  Chapter? chapter(int number) {
    for (final c in chapters) {
      if (c.number == number) return c;
    }
    return null;
  }

  List<Verse> inChapter(int number, {bool wisdomOnly = false}) => verses
      .where((v) => v.chapter == number && onPath(v, wisdomOnly: wisdomOnly))
      .toList();

  /// [v] and the verses read with it, in order ([v] alone if ungrouped).
  List<Verse> groupOf(Verse v) {
    if (!v.isGrouped) return [v];
    final lo = _parseOrder(v.groupStart), hi = _parseOrder(v.groupEnd);
    if (lo == null || hi == null) return [v];
    final g = verses.where((x) => x.order >= lo && x.order <= hi).toList();
    return g.isEmpty ? [v] : g;
  }

  /// The group (or single verse) before [v]'s group.
  List<Verse>? previousGroup(Verse v, {bool wisdomOnly = false}) {
    final p = previous(groupOf(v).first, wisdomOnly: wisdomOnly);
    return p == null ? null : groupOf(p);
  }

  /// The group (or single verse) after [v]'s group.
  List<Verse>? nextGroup(Verse v, {bool wisdomOnly = false}) {
    final n = next(groupOf(v).last, wisdomOnly: wisdomOnly);
    return n == null ? null : groupOf(n);
  }

  /// The verses of [v]'s passage that are in the library.
  List<Verse> passageOf(Verse v, {bool wisdomOnly = false}) {
    final s = v.passageStart == null ? null : byId(v.passageStart!);
    final e = v.passageEnd == null ? null : byId(v.passageEnd!);
    final lo = s?.order ?? _parseOrder(v.passageStart);
    final hi = e?.order ?? _parseOrder(v.passageEnd);
    if (lo == null || hi == null) return [v];
    final list = verses
        .where(
          (x) =>
              x.order >= lo &&
              x.order <= hi &&
              (x.id == v.id || onPath(x, wisdomOnly: wisdomOnly)),
        )
        .toList();
    return list.isEmpty ? [v] : list;
  }

  /// Verse of the day (D48): one self-contained item a day from
  /// [dailyVerseIds], in order, counted from the first launch; [offset]
  /// steps back or forward through the same list (Previous, Next, swipe).
  /// Falls back to the old walk when the data lacks the list's verses (the
  /// bundled sample).
  Verse today(DateTime now, DateTime firstLaunch, {int offset = 0}) {
    final days = DateTime(now.year, now.month, now.day)
        .difference(
          DateTime(firstLaunch.year, firstLaunch.month, firstLaunch.day),
        )
        .inDays;
    final daily = _daily ??= [for (final id in dailyVerseIds) ?byId(id)];
    if (daily.length == dailyVerseIds.length) {
      final n = daily.length;
      return daily[((days.abs() + offset) % n + n) % n];
    }
    // Never start in the middle of a group.
    final standard = verses
        .where((v) => !v.extra && (!v.isGrouped || v.groupStart == v.id))
        .toList();
    // Prefer verses on the Wisdom path when the data marks them.
    final wisdom = standard.where((v) => v.wisdom == true).toList();
    final list = wisdom.isNotEmpty
        ? wisdom
        : (standard.isEmpty ? verses : standard);
    final start = list.indexWhere(
      (v) => v.chapter > 2 || (v.chapter == 2 && v.verse >= 11),
    );
    final n = list.length;
    return list[((days.abs() + offset + (start < 0 ? 0 : start)) % n + n) % n];
  }

  List<Verse>? _daily;

  static int? _parseOrder(String? id) {
    if (id == null) return null;
    final parts = id.split('-').first.split('.');
    if (parts.length != 2) return null;
    final c = int.tryParse(parts[0]);
    final n = int.tryParse(parts[1]);
    return c == null || n == null ? null : c * 1000 + n;
  }
}
