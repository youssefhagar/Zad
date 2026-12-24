enum AdhkarCategory {
  morning,
  evening,
  afterPrayer,
  sleeping,
  waking,
  enteringHome,
  leavingHome,
  quranic,
  daily,
}

class AdhkarItem {
  AdhkarItem({
    required this.id,
    required this.categories,
    required this.titleAr,
    required this.arabic,
    required this.sourceKind,
    required this.sourceLabelAr,
    required this.count,
    required this.grading,
    required this.reviewStatus,
    this.surah,
    this.ayah,
  });

  factory AdhkarItem.fromJson(Map<String, dynamic> j) {
    final s = j['source'] as Map<String, dynamic>;
    final isQuran = s['kind'] == 'quran';
    return AdhkarItem(
      id: j['id'],
      categories: [
        for (final c in (j['categories'] as List))
          AdhkarCategory.values.byName(c),
      ],
      titleAr: j['title_ar'],
      arabic: j['arabic'],
      sourceKind: s['kind'],
      sourceLabelAr: isQuran
          ? 'القرآن الكريم، الآية ${s['ayah']} من السورة ${s['surah']}'
          : '${s['collection_ar']} (رقم الحديث ${s['number']} في ترقيم قاعدة البيانات المصدر)',
      count: (j['count'] as int?) ?? 1,
      grading: j['grading'] as String?,
      reviewStatus: j['reviewStatus'],
      surah: s['surah'],
      ayah: s['ayah'],
    );
  }

  final String id, titleAr, arabic, sourceKind, sourceLabelAr, reviewStatus;
  final List<AdhkarCategory> categories;
  final int count;

  /// Null = ZAD asserts no grading.
  final String? grading;
  final int? surah, ayah;
}

class AdhkarLibrary {
  AdhkarLibrary(this.items, this.emptyCategories);
  factory AdhkarLibrary.fromJson(Map<String, dynamic> j) => AdhkarLibrary(
        [for (final i in (j['items'] as List)) AdhkarItem.fromJson(i)],
        [
          for (final c in (j['emptyCategories'] as List))
            AdhkarCategory.values.byName(c),
        ],
      );
  final List<AdhkarItem> items;
  final List<AdhkarCategory> emptyCategories;
  List<AdhkarItem> inCategory(AdhkarCategory c) => [
        for (final i in items)
          if (i.categories.contains(c)) i,
      ];
}
