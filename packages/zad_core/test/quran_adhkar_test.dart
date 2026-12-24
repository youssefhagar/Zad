import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:zad_core/zad_core.dart';

/// Resolves an app asset whether tests run from packages/zad_core or the repo root.
String asset(String rel) =>
    File('../../$rel').existsSync() ? '../../$rel' : rel;

QuranData load() => QuranData.fromJson(
  jsonDecode(File(asset('assets/quran/hafs.json')).readAsStringSync()),
);

void main() {
  final q = load();

  group('Quran integrity', () {
    test('published totals', () {
      expect(q.verifyIntegrity(), isEmpty);
      expect(q.surahs.length, 114);
      expect(q.ayahCount, 6236);
      expect(QuranData.pageCount, 604);
    });

    test('known surah lengths', () {
      expect(q.surahs[0].ayahCount, 7);
      expect(q.surahs[1].ayahCount, 286);
      expect(q.surahs[113].ayahCount, 6);
      expect(q.surahs[8].hasBasmalah, isFalse); // At-Tawbah
    });

    test('refOf and ayahIndex are inverses for every ayah', () {
      for (var i = 0; i < q.ayahCount; i++) {
        final r = q.refOf(i);
        expect(q.ayahIndex(r.surah, r.ayah), i);
      }
    });

    test(
      'pages tile the text: concatenating all pages yields every ayah exactly once, in order',
      () {
        var last = -1;
        var ends = 0;
        for (var p = 1; p <= QuranData.pageCount; p++) {
          for (final item in q.page(p)) {
            if (item is AyahBlock) {
              for (final run in item.runs) {
                final idx = q.ayahIndex(run.ref.surah, run.ref.ayah);
                expect(idx >= last, isTrue, reason: 'order broken on page $p');
                last = idx;
                if (run.endsAyah) ends++;
              }
            }
          }
        }
        expect(ends, 6236);
        expect(last, 6235);
      },
    );

    test(
      'page text equals ayah text (ayah 2:255 reconstructed from pages)',
      () {
        final parts = <String>[];
        for (var p = q.pageOf(2, 255); p <= QuranData.pageCount; p++) {
          var done = false;
          for (final item in q.page(p)) {
            if (item is AyahBlock) {
              for (final run in item.runs) {
                if (run.ref.surah == 2 && run.ref.ayah == 255) {
                  parts.add(run.text);
                  if (run.endsAyah) done = true;
                }
              }
            }
          }
          if (done) break;
        }
        expect(
          parts.join(' '),
          '${q.ayahText(2, 255)} ${QuranData.ayahMark(255)}',
        );
      },
    );

    test(
      'first page starts with Al-Fatihah header; page 2 starts with Al-Baqarah and basmalah',
      () {
        final p1 = q.page(1);
        expect(p1.first is SurahHeader, isTrue);
        expect(
          p1.whereType<Basmalah>(),
          isEmpty,
        ); // ayah 1 of Fatiha is the basmalah itself
        final p2 = q.page(2);
        expect((p2.first as SurahHeader).surah.number, 2);
        expect(p2[1] is Basmalah, isTrue);
      },
    );

    test('juz navigation', () {
      expect(q.juzStartPage(1), 1);
      expect(q.juzStartAyah(1), const AyahRef(1, 1));
      expect(q.juzStartAyah(2), const AyahRef(2, 142));
      expect(q.juzStartAyah(30), const AyahRef(78, 1));
      expect(q.juzOf(2, 142), 2);
      expect(q.juzOf(2, 141), 1);
    });

    test('surah start page', () {
      expect(q.surahStartPage(1), 1);
      expect(q.surahStartPage(2), 2);
      expect(q.surahStartPage(114), 604);
    });

    test('search finds Ayat al-Kursi by diacritic-free words', () {
      final hits = q.search('الله لا اله الا هو الحي القيوم');
      expect(hits.map((h) => h.ref), contains(const AyahRef(2, 255)));
    });

    test('search of empty or unmatched text returns nothing', () {
      expect(q.search('   '), isEmpty);
      expect(q.search('zzzz'), isEmpty);
    });

    test('out of range access throws', () {
      expect(() => q.page(0), throwsRangeError);
      expect(() => q.page(605), throwsRangeError);
      expect(() => q.ayahIndex(1, 8), throwsRangeError);
    });
  });

  group('Adhkar data', () {
    final lib = AdhkarLibrary.fromJson(
      jsonDecode(File(asset('assets/adhkar/adhkar.json')).readAsStringSync()),
    );
    test('every item has Arabic text, a source and no invented grading', () {
      expect(lib.items, isNotEmpty);
      for (final i in lib.items) {
        expect(i.arabic.trim(), isNotEmpty);
        expect(i.sourceLabelAr, isNotEmpty);
        expect(i.grading, isNull);
        expect(i.reviewStatus, 'awaiting_scholar_review');
      }
    });

    test('Quranic items equal the Quran data verbatim', () {
      for (final i in lib.items.where((i) => i.sourceKind == 'quran')) {
        expect(i.arabic, q.ayahText(i.surah!, i.ayah!));
      }
    });

    test(
      'categories without verified content are declared empty, not filled',
      () {
        expect(lib.emptyCategories, contains(AdhkarCategory.leavingHome));
        for (final c in lib.emptyCategories) {
          expect(lib.inCategory(c), isEmpty);
        }
      },
    );
  });
}
