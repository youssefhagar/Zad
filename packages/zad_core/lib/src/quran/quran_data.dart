/// Read-only index over the bundled Hafs mushaf JSON (quran-text 0.1.0, KFGQPC text).
/// The text is never altered: words are joined with single spaces and the
/// release's own marks are re-attached exactly as its `layers.text.reattach`
/// note describes.
class SurahInfo {
  const SurahInfo(
    this.number,
    this.nameAr,
    this.nameEn,
    this.makki,
    this.ayahCount,
    this.firstAyahIndex,
    this.hasBasmalah,
  );
  final int number;
  final String nameAr, nameEn;
  final bool makki;
  final int ayahCount, firstAyahIndex;
  final bool hasBasmalah;
}

class AyahRef {
  const AyahRef(this.surah, this.ayah);
  final int surah, ayah;
  @override
  bool operator ==(Object other) =>
      other is AyahRef && other.surah == surah && other.ayah == ayah;
  @override
  int get hashCode => Object.hash(surah, ayah);
  @override
  String toString() => '$surah:$ayah';
}

/// A run of one ayah's words that lies on a single page.
class AyahRun {
  const AyahRun(this.ref, this.text, {required this.endsAyah});
  final AyahRef ref;

  /// Words with their marks; includes the end-of-ayah sign and number when [endsAyah].
  final String text;
  final bool endsAyah;
}

sealed class PageItem {}

class SurahHeader extends PageItem {
  SurahHeader(this.surah);
  final SurahInfo surah;
}

class Basmalah extends PageItem {
  Basmalah(this.text);
  final String text;
}

class AyahBlock extends PageItem {
  AyahBlock(this.runs);
  final List<AyahRun> runs;
}

class SearchHit {
  const SearchHit(this.ref, this.snippet);
  final AyahRef ref;
  final String snippet;
}

class QuranData {
  QuranData.fromJson(Map<String, dynamic> j)
      : _words = (j['words'] as List).cast<String>(),
        _imlai = [for (final e in (j['rasm_imlai'] as List)) e as String?],
        _ayahStarts = (j['ayah_starts'] as List).cast<int>(),
        _pageStarts = (j['page_starts'] as List).cast<int>(),
        _juzStarts = (j['juz_starts'] as List).cast<int>(),
        _surahStarts = (j['surah_starts'] as List).cast<int>(),
        _signs = [
          for (final m in (j['mark_types'] as List))
            (m as Map)['sign'] as String,
        ],
        _signBefore = [
          for (final m in (j['mark_types'] as List))
            (m as Map)['side'] == 'before',
        ],
        version = (j['counting'] as Map?)?['system'] == null
            ? 'unknown'
            : '${(j['mushaf'] as Map)['key']} ${j['format_version']} (generated ${j['generated']})',
        surahs = [
          for (final s in (j['surahs'] as List))
            SurahInfo(
              s['number'],
              s['name_ar'],
              s['name_en'],
              s['revelation'] == 'makki',
              s['ayah_count'],
              s['first_ayah'],
              s['has_basmalah'] == true,
            ),
        ] {
    for (final m in (j['marks'] as List)) {
      (_marksAt[m[0] as int] ??= []).add(m[1] as int);
    }
    _ayahSurah = List.filled(_ayahStarts.length, 0);
    for (final s in surahs) {
      for (var a = 0; a < s.ayahCount; a++) {
        _ayahSurah[s.firstAyahIndex + a] = s.number;
      }
    }
  }

  final List<String> _words;
  final List<String?> _imlai;
  final List<int> _ayahStarts, _pageStarts, _juzStarts, _surahStarts;
  final List<String> _signs;
  final List<bool> _signBefore;
  final Map<int, List<int>> _marksAt = {};
  late final List<int> _ayahSurah;
  final String version;
  final List<SurahInfo> surahs;

  static const pageCount = 604;
  static const juzCount = 30;
  int get ayahCount => _ayahStarts.length;

  int _ayahEndWord(int i) =>
      i + 1 < _ayahStarts.length ? _ayahStarts[i + 1] : _words.length;

  int ayahIndex(int surah, int ayah) {
    final s = surahs[surah - 1];
    if (ayah < 1 || ayah > s.ayahCount) throw RangeError('ayah $surah:$ayah');
    return s.firstAyahIndex + ayah - 1;
  }

  AyahRef refOf(int index) => AyahRef(
        _ayahSurah[index],
        index - surahs[_ayahSurah[index] - 1].firstAyahIndex + 1,
      );

  String _wordWithMarks(int w) {
    var t = _words[w];
    for (final m in _marksAt[w] ?? const <int>[]) {
      t = _signBefore[m] ? '${_signs[m]} $t' : '$t${_signs[m]}';
    }
    return t;
  }

  static String ayahMark(int n) =>
      '۝${n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join()}';

  /// Text of one ayah with its marks, without the end-of-ayah number.
  String ayahText(int surah, int ayah) {
    final i = ayahIndex(surah, ayah);
    return [
      for (var w = _ayahStarts[i]; w < _ayahEndWord(i); w++) _wordWithMarks(w),
    ].join(' ');
  }

  int pageOfWord(int w) {
    var lo = 0, hi = _pageStarts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (_pageStarts[mid] <= w) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }

  /// Page on which the ayah begins (1-based).
  int pageOf(int surah, int ayah) =>
      pageOfWord(_ayahStarts[ayahIndex(surah, ayah)]);

  int juzOfWord(int w) {
    var j = 0;
    while (j + 1 < _juzStarts.length && _juzStarts[j + 1] <= w) {
      j++;
    }
    return j + 1;
  }

  int juzOf(int surah, int ayah) =>
      juzOfWord(_ayahStarts[ayahIndex(surah, ayah)]);

  /// Page on which a juz begins.
  int juzStartPage(int juz) => pageOfWord(_juzStarts[juz - 1]);

  AyahRef juzStartAyah(int juz) {
    final w = _juzStarts[juz - 1];
    var lo = 0, hi = _ayahStarts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (_ayahStarts[mid] <= w) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return refOf(lo);
  }

  int surahStartPage(int surah) => pageOfWord(_surahStarts[surah - 1]);

  /// Everything printed on [page] (1-based), in order.
  List<PageItem> page(int page) {
    if (page < 1 || page > pageCount) throw RangeError('page $page');
    final start = _pageStarts[page - 1];
    final end = page < pageCount ? _pageStarts[page] : _words.length;
    final items = <PageItem>[];
    var runs = <AyahRun>[];
    void flush() {
      if (runs.isNotEmpty) items.add(AyahBlock(runs));
      runs = <AyahRun>[];
    }

    var ayah = _ayahIndexOfWord(start);
    var buf = <String>[];
    void closeRun(int idx, bool ends) {
      if (buf.isEmpty) return;
      final ref = refOf(idx);
      runs.add(
        AyahRun(
          ref,
          buf.join(' ') + (ends ? ' ${ayahMark(ref.ayah)}' : ''),
          endsAyah: ends,
        ),
      );
      buf = <String>[];
    }

    for (var w = start; w < end; w++) {
      final si = _surahStarts.indexOf(w);
      if (si >= 0) {
        closeRun(ayah, false);
        flush();
        final s = surahs[si];
        items.add(SurahHeader(s));
        if (s.hasBasmalah && s.number != 1) {
          items.add(
            Basmalah(
              [for (var b = 0; b < _ayahEndWord(0); b++) _wordWithMarks(b)]
                  .join(' '),
            ),
          );
        }
      }
      if (w == _ayahStarts[ayah] && buf.isNotEmpty) {
        closeRun(ayah - 1 < 0 ? 0 : ayah - 1, false);
      }
      buf.add(_wordWithMarks(w));
      if (w + 1 == _ayahEndWord(ayah)) {
        closeRun(ayah, true);
        if (ayah + 1 < _ayahStarts.length) ayah++;
      }
    }
    closeRun(ayah, false);
    flush();
    return items;
  }

  int _ayahIndexOfWord(int w) {
    var lo = 0, hi = _ayahStarts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (_ayahStarts[mid] <= w) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  late final List<String> _folded = [
    for (var w = 0; w < _words.length; w++) fold(_imlai[w] ?? _words[w]),
  ];

  static final _drop = RegExp(r'[ؐ-ًؚ-ٰٟۖ-ۭـ​-‏]');

  /// Search fold: strips marks, unifies alef/ya/waw/ta-marbuta forms.
  static String fold(String s) => s
      .replaceAll(_drop, '')
      .replaceAll(RegExp('[ٱأإآ]'), 'ا')
      .replaceAll(RegExp('[ىئ]'), 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ة', 'ه');

  /// Ayat whose folded text contains the folded query (word-sequence match).
  List<SearchHit> search(String query, {int limit = 100}) {
    final q = fold(query.trim())
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (q.isEmpty) return const [];
    final hits = <SearchHit>[];
    for (var a = 0; a < _ayahStarts.length && hits.length < limit; a++) {
      final ws = [
        for (var w = _ayahStarts[a]; w < _ayahEndWord(a); w++) _folded[w],
      ];
      outer:
      for (var i = 0; i + q.length <= ws.length; i++) {
        for (var k = 0; k < q.length; k++) {
          if (!ws[i + k].contains(q[k])) continue outer;
        }
        final r = refOf(a);
        hits.add(SearchHit(r, ayahText(r.surah, r.ayah)));
        break;
      }
    }
    return hits;
  }

  /// Basic integrity facts, checked against the published totals.
  List<String> verifyIntegrity() {
    final problems = <String>[];
    if (surahs.length != 114) {
      problems.add('surah count ${surahs.length} != 114');
    }
    if (ayahCount != 6236) problems.add('ayah count $ayahCount != 6236');
    if (_pageStarts.length != pageCount) {
      problems.add('page count ${_pageStarts.length}');
    }
    if (_juzStarts.length != juzCount) {
      problems.add('juz count ${_juzStarts.length}');
    }
    if (_words.length != _imlai.length) {
      problems.add('words/rasm length mismatch');
    }
    var sum = 0;
    for (final s in surahs) {
      sum += s.ayahCount;
    }
    if (sum != 6236) problems.add('sum of surah ayah counts $sum');
    return problems;
  }
}
