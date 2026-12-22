import 'package:flutter/material.dart';

import '../core/text/arabic_search.dart';

/// Static taxonomy shared with the web app — offline-cached so the core
/// screens work without a connection. Mirrors `/root/finili/app/lib/taxonomy.ts`.
class Taxonomy {
  Taxonomy._();

  /// All 69 official Algerian wilayas (58 historical + 11 newly promoted
  /// wilayas 59–69 including 68 بوسعادة / Bou Saâda).
  static const List<({String id, String name})> wilayas = [
    (id: '01', name: 'أدرار'),
    (id: '02', name: 'الشلف'),
    (id: '03', name: 'الأغواط'),
    (id: '04', name: 'أم البواقي'),
    (id: '05', name: 'باتنة'),
    (id: '06', name: 'بجاية'),
    (id: '07', name: 'بسكرة'),
    (id: '08', name: 'بشار'),
    (id: '09', name: 'البليدة'),
    (id: '10', name: 'البويرة'),
    (id: '11', name: 'تمنراست'),
    (id: '12', name: 'تبسة'),
    (id: '13', name: 'تلمسان'),
    (id: '14', name: 'تيارت'),
    (id: '15', name: 'تيزي وزو'),
    (id: '16', name: 'الجزائر'),
    (id: '17', name: 'الجلفة'),
    (id: '18', name: 'جيجل'),
    (id: '19', name: 'سطيف'),
    (id: '20', name: 'سعيدة'),
    (id: '21', name: 'سكيكدة'),
    (id: '22', name: 'سيدي بلعباس'),
    (id: '23', name: 'عنابة'),
    (id: '24', name: 'قالمة'),
    (id: '25', name: 'قسنطينة'),
    (id: '26', name: 'المدية'),
    (id: '27', name: 'مستغانم'),
    (id: '28', name: 'المسيلة'),
    (id: '29', name: 'معسكر'),
    (id: '30', name: 'ورقلة'),
    (id: '31', name: 'وهران'),
    (id: '32', name: 'البيض'),
    (id: '33', name: 'إليزي'),
    (id: '34', name: 'برج بوعريريج'),
    (id: '35', name: 'بومرداس'),
    (id: '36', name: 'الطارف'),
    (id: '37', name: 'تندوف'),
    (id: '38', name: 'تيسمسيلت'),
    (id: '39', name: 'الوادي'),
    (id: '40', name: 'خنشلة'),
    (id: '41', name: 'سوق أهراس'),
    (id: '42', name: 'تيبازة'),
    (id: '43', name: 'ميلة'),
    (id: '44', name: 'عين الدفلى'),
    (id: '45', name: 'النعامة'),
    (id: '46', name: 'عين تموشنت'),
    (id: '47', name: 'غرداية'),
    (id: '48', name: 'غليزان'),
    (id: '49', name: 'تيميمون'),
    (id: '50', name: 'برج باجي مختار'),
    (id: '51', name: 'أولاد جلال'),
    (id: '52', name: 'بني عباس'),
    (id: '53', name: 'عين صالح'),
    (id: '54', name: 'عين قزام'),
    (id: '55', name: 'تقرت'),
    (id: '56', name: 'جانت'),
    (id: '57', name: 'المغير'),
    (id: '58', name: 'المنيعة'),
    (id: '59', name: 'آفلو'),
    (id: '60', name: 'بريكة'),
    (id: '61', name: 'القنطرة'),
    (id: '62', name: 'بير العاتر'),
    (id: '63', name: 'العريشة'),
    (id: '64', name: 'قصر الشلالة'),
    (id: '65', name: 'عين وسارة'),
    (id: '66', name: 'مسعد'),
    (id: '67', name: 'قصر البخاري'),
    (id: '68', name: 'بوسعادة'),
    (id: '69', name: 'الأبيض سيدي الشيخ'),
  ];

  static const Map<String, String> wilayaLatin = {
    '01': 'Adrar',
    '02': 'Chlef',
    '03': 'Laghouat',
    '04': 'Oum El Bouaghi',
    '05': 'Batna',
    '06': 'Bejaia',
    '07': 'Biskra',
    '08': 'Bechar',
    '09': 'Blida',
    '10': 'Bouira',
    '11': 'Tamanrasset',
    '12': 'Tebessa',
    '13': 'Tlemcen',
    '14': 'Tiaret',
    '15': 'Tizi Ouzou',
    '16': 'Alger Algiers',
    '17': 'Djelfa',
    '18': 'Jijel',
    '19': 'Setif',
    '20': 'Saida',
    '21': 'Skikda',
    '22': 'Sidi Bel Abbes',
    '23': 'Annaba',
    '24': 'Guelma',
    '25': 'Constantine',
    '26': 'Medea',
    '27': 'Mostaganem',
    '28': "M'Sila Msila",
    '29': 'Mascara',
    '30': 'Ouargla',
    '31': 'Oran',
    '32': 'El Bayadh',
    '33': 'Illizi',
    '34': 'Bordj Bou Arreridj BBA',
    '35': 'Boumerdes',
    '36': 'El Tarf',
    '37': 'Tindouf',
    '38': 'Tissemsilt',
    '39': 'El Oued',
    '40': 'Khenchela',
    '41': 'Souk Ahras',
    '42': 'Tipaza',
    '43': 'Mila',
    '44': 'Ain Defla',
    '45': 'Naama',
    '46': 'Ain Temouchent',
    '47': 'Ghardaia',
    '48': 'Relizane',
    '49': 'Timimoun',
    '50': 'Bordj Badji Mokhtar',
    '51': 'Ouled Djellal',
    '52': 'Beni Abbes',
    '53': 'In Salah Ain Salah',
    '54': 'In Guezzam Ain Guezzam',
    '55': 'Touggourt',
    '56': 'Djanet',
    '57': "El M'Ghair El Mghair",
    '58': 'El Menia El Golea',
    '59': 'Aflou',
    '60': 'Barika',
    '61': 'El Kantara',
    '62': 'Bir El Ater',
    '63': 'El Aricha',
    '64': 'Ksar Chellala',
    '65': 'Ain Oussera',
    '66': 'Messaad',
    '67': 'Ksar El Boukhari',
    '68': 'Bou Saada Boussaada Bousaada',
    '69': 'El Abiodh Sidi Cheikh',
  };

  /// Instant filter for the Wilaya picker sheet by Arabic name, Latin name, or code.
  static List<({String id, String name})> searchWilayas(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return wilayas;
    return [
      for (final w in wilayas)
        if (ArabicSearch.matches(trimmed, [
          w.id,
          '${int.tryParse(w.id) ?? w.id}',
          w.name,
          wilayaLatin[w.id] ?? '',
        ]))
          w,
    ];
  }

  /// Service categories — the professional taxonomy of the marketplace.
  ///
  /// `icon` is a bundled Material icon, deliberately NOT an emoji: emoji render
  /// as tofu boxes on many older Android builds (that is why one tile in the
  /// old UI showed an empty rectangle), and the old set even reused 🏛️ twice.
  /// `tint`/`wash` are explicit colours so a tile can never inherit a bad one.
  static const List<
      ({String slug, String name, IconData icon, Color tint, Color wash})>
      categories = [
    (
      slug: 'construction',
      name: 'بناء عام وهيكل',
      icon: Icons.engineering_rounded,
      tint: Color(0xFF2C5FA8),
      wash: Color(0xFFEAF1FB)
    ),
    (
      slug: 'renovation',
      name: 'ترميم وتجديد',
      icon: Icons.handyman_rounded,
      tint: Color(0xFFB8790F),
      wash: Color(0xFFFDF3E3)
    ),
    (
      slug: 'general_finishing',
      name: 'تشطيب عام وتسليم مفتاح',
      icon: Icons.key_rounded,
      tint: Color(0xFF1E8E5A),
      wash: Color(0xFFE7F5EE)
    ),
    (
      slug: 'painting',
      name: 'دهان وطلاء ديكوري',
      icon: Icons.format_paint_rounded,
      tint: Color(0xFF8E44AD),
      wash: Color(0xFFF4EAF8)
    ),
    (
      slug: 'plaster_drywall',
      name: 'جبس بورد وديكور',
      icon: Icons.layers_rounded,
      tint: Color(0xFFA9603C),
      wash: Color(0xFFF8EDE7)
    ),
    (
      slug: 'plumbing',
      name: 'سباكة وترصيص صحي',
      icon: Icons.plumbing_rounded,
      tint: Color(0xFF1F7FB8),
      wash: Color(0xFFE8F4FA)
    ),
    (
      slug: 'electrical',
      name: 'كهرباء وإنارة',
      icon: Icons.electrical_services_rounded,
      tint: Color(0xFFA87A0A),
      wash: Color(0xFFFDF6E3)
    ),
    (
      slug: 'tiling_marble',
      name: 'بلاط وسيراميك ورخام',
      icon: Icons.grid_view_rounded,
      tint: Color(0xFF4A5568),
      wash: Color(0xFFEEF0F3)
    ),
    (
      slug: 'carpentry_aluminum',
      name: 'نجارة خشب وألمنيوم',
      icon: Icons.window_rounded,
      tint: Color(0xFF137E7E),
      wash: Color(0xFFE6F4F4)
    ),
    (
      slug: 'ironwork_welding',
      name: 'حدادة وتلحيم',
      icon: Icons.construction_rounded,
      tint: Color(0xFF5B6472),
      wash: Color(0xFFEFF0F2)
    ),
    (
      slug: 'waterproofing_insulation',
      name: 'عزل مائي وحراري',
      icon: Icons.water_drop_rounded,
      tint: Color(0xFF0E7C9B),
      wash: Color(0xFFE6F3F7)
    ),
    (
      slug: 'hvac_heating',
      name: 'تكييف وتدفئة',
      icon: Icons.ac_unit_rounded,
      tint: Color(0xFF2A7DE1),
      wash: Color(0xFFEAF2FE)
    ),
    (
      slug: 'epoxy_flooring',
      name: 'إيبوكسي وأرضيات',
      icon: Icons.texture_rounded,
      tint: Color(0xFF4C51A8),
      wash: Color(0xFFECECF9)
    ),
    (
      slug: 'landscaping_exterior',
      name: 'تهيئة خارجية وحدائق',
      icon: Icons.park_rounded,
      tint: Color(0xFF2E8B3D),
      wash: Color(0xFFE9F5EA)
    ),
    (
      slug: 'venetian_plaster',
      name: 'جبس فينيسي وستوكو',
      icon: Icons.brush_rounded,
      tint: Color(0xFFB5537A),
      wash: Color(0xFFFAEDF2)
    ),
    (
      slug: 'wallpaper',
      name: 'ورق جدران',
      icon: Icons.wallpaper_rounded,
      tint: Color(0xFF7A5AF8),
      wash: Color(0xFFF0EDFE)
    ),
  ];

  /// Legacy / cross-platform slugs that must resolve to a canonical category.
  ///
  /// The web v1 app (`app/lib/constants.ts`), older mobile builds and manual
  /// rows have all written different dialects into the same `projects.category`
  /// column. Every lookup resolves through here so an Algerian user never sees
  /// a raw English slug in an otherwise Arabic screen.
  static const Map<String, String> _aliases = {
    // web v1 specialty list -> canonical
    'decorative_paint': 'painting',
    'general_painting': 'painting',
    'texture_coating': 'painting',
    'metallic_paint': 'painting',
    'wood_effect': 'painting',
    'exterior_paint': 'painting',
    'painting_decorative': 'painting',
    // finishes that the app already folds into venetian_plaster
    'stucco': 'venetian_plaster',
    'tadelakt': 'venetian_plaster',
    // seamless coatings
    'epoxy': 'epoxy_flooring',
    'travertine': 'tiling_marble',
    'microcement': 'epoxy_flooring',
    'micro_cement': 'epoxy_flooring',
    // marble / stone finishes
    'marble_effect': 'tiling_marble',
    // gypsum
    'plaster_decor': 'plaster_drywall',
    'gypsum': 'plaster_drywall',
    // misc long forms
    'general_construction': 'construction',
    'landscaping': 'landscaping_exterior',
  };

  /// Resolve any slug dialect to a canonical category slug.
  static String canonical(String slug) {
    final s = slug.trim().toLowerCase();
    if (s.isEmpty || _isKnown(s)) return s;
    // hyphen / space variants of a real slug (e.g. 'venetian-plaster')
    final underscored = s.replaceAll('-', '_').replaceAll(' ', '_');
    if (_isKnown(underscored)) return underscored;
    return _aliases[s] ?? _aliases[underscored] ?? s;
  }

  static bool _isKnown(String s) {
    for (final c in categories) {
      if (c.slug == s) return true;
    }
    return false;
  }

  static String categoryName(String slug) {
    final s = canonical(slug);
    for (final c in categories) {
      if (c.slug == s) return c.name;
    }
    // Never leak a raw English slug into the Arabic UI.
    return 'خدمات عامة';
  }

  static IconData categoryIcon(String slug) {
    final s = canonical(slug);
    for (final c in categories) {
      if (c.slug == s) return c.icon;
    }
    return Icons.handyman_rounded;
  }

  static Color categoryTint(String slug) {
    final s = canonical(slug);
    for (final c in categories) {
      if (c.slug == s) return c.tint;
    }
    return const Color(0xFF5B6472);
  }

  static Color categoryWash(String slug) {
    final s = canonical(slug);
    for (final c in categories) {
      if (c.slug == s) return c.wash;
    }
    return const Color(0xFFEFF0F2);
  }

  /// The Arabic name of [id], or **null** when the code is blank or is not one
  /// of the 58 wilayas this build knows.
  ///
  /// Found 26 Sep 2026, and it is the same defect class as the five "unmeasured
  /// number" fixes this loop has already shipped, on the one field that decides
  /// where a job is. The old body was:
  ///
  ///     for (final w in wilayas) { if (w.id == id) return w.name; }
  ///     return 'الجزائر';
  ///
  /// That last line answered "I do not know" with **the capital's name**. Two
  /// shapes reach it, and neither is hypothetical:
  ///
  ///   * **A blank code.** `Project.fromJson` reads
  ///     `wilaya: (json['wilaya'] as String?) ?? ''`, so a project row the
  ///     server sent without a wilaya became `''` — and `''` is not in the
  ///     table, so every project card, the status row and the detail header
  ///     printed **«الجزائر»** for a job whose location nobody had stated.
  ///   * **A code this build has not heard of.** The table is a compile-time
  ///     list of 58. D1 adding a wilaya, a code reformatted to `'9'` instead of
  ///     `'09'`, or a `user_wilaya` written by any other client all land on the
  ///     same line, and a project 350 km from Algiers is labelled Algiers.
  ///
  /// Neither is cosmetic. A contractor filtering «الجزائر» to find work near
  /// him is sent to the one wilaya this getter names when it is wrong, and the
  /// other 57 are right — so the error is invisible to everyone but the man who
  /// cannot find the job that is 40 km outside his own gate.
  ///
  /// Null is the answer this app gives every other thing it cannot measure: a
  /// caller that can drop the clause drops it, and a caller that must print
  /// something prints nothing rather than a place. See [wilayaName] for the
  /// total form, kept only for the call sites that already hold a real code.
  static String? wilayaNameOrNull(String? id) {
    final key = id?.trim() ?? '';
    if (key.isEmpty) return null;
    final padded = int.tryParse(key)?.toString().padLeft(2, '0') ?? key;
    for (final w in wilayas) {
      if (w.id == padded || w.name == key) return w.name;
    }
    return null;
  }

  /// The Arabic name of [id], never null.
  ///
  /// **The fallback is «—», a dash, and not a wilaya.** This form exists for the
  /// call sites whose code is provably one of ours — the pickers read
  /// [wilayas] to build their own list, and the GPS path reads
  /// `wilaya_centers.dart`, whose keys [wilaya_gps_test] pins to [wilayas] — so
  /// the fallback is unreachable there and is a guard against a future caller
  /// wiring an unknown code in by accident. It is a dash because that is what
  /// «I have nothing to print» looks like everywhere else in this app; it must
  /// never become the name of a place.
  ///
  /// Any row fed by **server** data must use [wilayaNameOrNull] instead: that
  /// is where a missing or drifted code is a real, reachable shape.
  static String wilayaName(String id) => wilayaNameOrNull(id) ?? '—';
}