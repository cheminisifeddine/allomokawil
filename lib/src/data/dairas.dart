import 'dart:convert';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;

import '../core/text/arabic_search.dart';

/// One Algerian Daïra (الدائرة) — Arabic display name plus Latin spelling for
/// bilingual search.
class Daira {
  const Daira(this.name, this.latin);

  final String name;
  final String latin;

  String get ar => name;
  String get fr => latin;

  @override
  String toString() => '$name ($latin)';
}

/// Offline index of all Algerian Daïras across all 69 wilayas (including the
/// 11 newly promoted wilayas 59–69 such as 68 بوسعادة).
class DairaIndex {
  DairaIndex._();

  static final DairaIndex instance = DairaIndex._();

  static const String assetPath = 'assets/data/dairas_dz.json';

  Map<String, List<Daira>> _byWilaya = const {};
  Future<void>? _loading;

  bool get isLoaded => _byWilaya.isNotEmpty;

  int get total =>
      _byWilaya.values.fold(0, (sum, list) => sum + list.length);

  Future<void> ensureLoaded() => isLoaded ? Future.value() : load();

  Future<void> load() {
    final pending = _loading;
    if (pending != null) return pending;
    final attempt = _parse();
    _loading = attempt;
    return attempt.whenComplete(() {
      if (!identical(_loading, attempt)) return;
      _loading = null;
      final bundle = rootBundle;
      if (bundle is CachingAssetBundle) bundle.clear();
    });
  }

  Future<void> _parse() async {
    final raw = await rootBundle.loadString(assetPath);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final dairas = data['dairas'] as Map<String, dynamic>;

    _byWilaya = {
      for (final entry in dairas.entries)
        _key(entry.key): [
          for (final row in (entry.value as List))
            Daira((row as List)[0] as String, row[1] as String),
        ],
    };
  }

  static String _key(String wilayaId) {
    final n = int.tryParse(wilayaId.trim());
    return n == null ? wilayaId.trim() : n.toString().padLeft(2, '0');
  }

  Future<List<Daira>> forWilaya(String wilayaId) async {
    await load();
    return inWilaya(wilayaId);
  }

  List<Daira> inWilaya(String wilayaId) =>
      _byWilaya[_key(wilayaId)] ?? const <Daira>[];

  List<Daira> search(String wilayaId, String query) {
    final all = inWilaya(wilayaId);
    if (query.trim().isEmpty) return all;
    return [
      for (final d in all)
        if (ArabicSearch.matches(query, [d.name, d.latin])) d,
    ];
  }

  void resetForTest() {
    _byWilaya = const {};
    _loading = null;
  }
}
