import 'dart:convert';

/// Minimal synchronous key-value contract (SharedPreferences in the app,
/// a map in tests). Drift/SQLite was not used: see docs/ARCHITECTURE.md.
abstract class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Iterable<String> get keys;
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> _m = {};
  @override
  String? read(String key) => _m[key];
  @override
  Future<void> write(String key, String value) async => _m[key] = value;
  @override
  Future<void> delete(String key) async => _m.remove(key);
  @override
  Iterable<String> get keys => _m.keys.toList();
}

const _prefix = 'zad.';
const schemaVersion = 1;

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Repo {
  Repo(this.store);
  final KeyValueStore store;

  Map<String, dynamic> map(String key) {
    final raw = store.read('$_prefix$key');
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {}; // corrupt entry: start clean rather than crash
    }
  }

  List<dynamic> list(String key) {
    final raw = store.read('$_prefix$key');
    if (raw == null) return [];
    try {
      return List<dynamic>.from(jsonDecode(raw) as List);
    } catch (_) {
      return [];
    }
  }

  Future<void> put(String key, Object value) =>
      store.write('$_prefix$key', jsonEncode(value));
}

/// Bookmarks and reading progress. Page numbers are mushaf pages 1..604.
class QuranRepo extends Repo {
  QuranRepo(super.store);

  List<String> bookmarks() => [for (final b in list('bookmarks')) b as String];
  Future<bool> toggleBookmark(int surah, int ayah) async {
    final b = bookmarks();
    final k = '$surah:$ayah';
    final added = !b.remove(k);
    if (added) b.add(k);
    await put('bookmarks', b);
    return added;
  }

  int get lastPage => (map('quran')['lastPage'] as int?) ?? 1;
  bool get hasLastPage => map('quran').containsKey('lastPage');
  Future<void> setLastPage(int page) async =>
      put('quran', {...map('quran'), 'lastPage': page.clamp(1, 604)});

  int get dailyGoalPages => (map('quran')['goal'] as int?) ?? 2;
  Future<void> setGoal(int pages) async =>
      put('quran', {...map('quran'), 'goal': pages.clamp(1, 604)});

  /// Records that [page] was opened/read on [day]; never lowers progress.
  Future<void> markRead(int page, DateTime day) async {
    final q = map('quran');
    final read = {for (final p in (q['read'] as List? ?? const [])) p as int};
    read.add(page);
    final hist = Map<String, dynamic>.from(q['hist'] as Map? ?? {});
    final today = {
      for (final p in (hist[dayKey(day)] as List? ?? const [])) p as int,
    }..add(page);
    hist[dayKey(day)] = today.toList()..sort();
    await put('quran', {
      ...q,
      'lastPage': page,
      'read': read.toList()..sort(),
      'hist': hist,
    });
  }

  int pagesReadOn(DateTime day) =>
      ((map('quran')['hist'] as Map?)?[dayKey(day)] as List?)?.length ?? 0;
  int get khatmahPagesRead => (map('quran')['read'] as List?)?.length ?? 0;
  double get khatmahProgress => khatmahPagesRead / 604;
  int get khatmahCount => (map('quran')['khatmat'] as int?) ?? 0;

  /// Starts a new khatmah after completion (all 604 pages read).
  Future<bool> completeKhatmahIfDone() async {
    final q = map('quran');
    if (khatmahPagesRead < 604) return false;
    await put('quran', {...q, 'read': <int>[], 'khatmat': khatmahCount + 1});
    return true;
  }
}

class AdhkarRepo extends Repo {
  AdhkarRepo(super.store);
  Set<String> favorites() => {for (final f in list('adhkar.fav')) f as String};
  Future<void> toggleFavorite(String id) async {
    final f = favorites();
    if (!f.remove(id)) f.add(id);
    await put('adhkar.fav', f.toList());
  }

  int done(String id, DateTime day) =>
      (map('adhkar.done')['${dayKey(day)}|$id'] as int?) ?? 0;
  Future<int> increment(String id, int target, DateTime day) async {
    final m = map('adhkar.done');
    final k = '${dayKey(day)}|$id';
    final n = ((m[k] as int?) ?? 0) + 1;
    if (n > target) return target;
    m[k] = n;
    await put('adhkar.done', m);
    return n;
  }
}

class TasbeehSession {
  TasbeehSession(this.day, this.dhikr, this.count, this.target);
  final String day, dhikr;
  final int count, target;
  Map<String, dynamic> toJson() => {
        'd': day,
        'z': dhikr,
        'c': count,
        't': target,
      };
}

class TasbeehRepo extends Repo {
  TasbeehRepo(super.store);
  List<TasbeehSession> sessions() => [
        for (final s in list('tasbeeh'))
          TasbeehSession(s['d'], s['z'], s['c'], s['t']),
      ];
  Future<void> saveSession(
    DateTime day,
    String dhikr,
    int count,
    int target,
  ) async {
    if (count <= 0) return;
    final s = list('tasbeeh')
      ..add(TasbeehSession(dayKey(day), dhikr, count, target).toJson());
    await put('tasbeeh', s.length > 500 ? s.sublist(s.length - 500) : s);
  }

  int totalOn(DateTime day) => sessions()
      .where((s) => s.day == dayKey(day))
      .fold(0, (a, s) => a + s.count);
}

enum FastKind { voluntary, ramadan, makeup }

class FastingRepo extends Repo {
  FastingRepo(super.store);
  Map<String, String> records() => {
        for (final e in map('fasting.days').entries) e.key: e.value as String,
      };
  FastKind? kindOn(DateTime day) {
    final v = records()[dayKey(day)];
    return v == null ? null : FastKind.values.byName(v);
  }

  Future<void> setFast(DateTime day, FastKind? kind) async {
    final m = map('fasting.days');
    if (kind == null) {
      m.remove(dayKey(day));
    } else {
      m[dayKey(day)] = kind.name;
    }
    await put('fasting.days', m);
  }

  /// Ramadan days the user says they missed (personal tracking, not a ruling).
  int get missedRamadan => (map('fasting.makeup')['missed'] as int?) ?? 0;
  Future<void> setMissed(int n) async =>
      put('fasting.makeup', {'missed': n < 0 ? 0 : n});
  int get makeupDone =>
      records().values.where((v) => v == FastKind.makeup.name).length;
  int get makeupRemaining => (missedRamadan - makeupDone).clamp(0, 1 << 30);

  /// Personal weekly goal: number of voluntary fasts per week (0 = none).
  int get weeklyGoal => (map('fasting.goal')['week'] as int?) ?? 0;
  Future<void> setWeeklyGoal(int n) async =>
      put('fasting.goal', {'week': n.clamp(0, 7)});
}

class Habit {
  Habit(this.id, this.title, {this.builtin = false});
  final String id, title;
  final bool builtin;
  Map<String, dynamic> toJson() => {'id': id, 't': title, 'b': builtin};
}

const defaultHabits = <(String, String)>[
  ('fajr', 'الفجر'),
  ('dhuhr', 'الظهر'),
  ('asr', 'العصر'),
  ('maghrib', 'المغرب'),
  ('isha', 'العشاء'),
  ('adhkar_morning', 'أذكار الصباح'),
  ('adhkar_evening', 'أذكار المساء'),
  ('quran', 'قراءة القرآن'),
  ('duha', 'الضحى'),
  ('witr', 'الوتر'),
];

class WorshipRepo extends Repo {
  WorshipRepo(super.store);

  List<Habit> habits() {
    final raw = list('worship.habits');
    if (raw.isEmpty) {
      return [for (final h in defaultHabits) Habit(h.$1, h.$2, builtin: true)];
    }
    return [
      for (final h in raw) Habit(h['id'], h['t'], builtin: h['b'] == true),
    ];
  }

  Future<void> addHabit(String title) async {
    final t = title.trim();
    if (t.isEmpty) throw ArgumentError('empty title');
    final h = habits()
      ..add(Habit('c${DateTime.now().microsecondsSinceEpoch}', t));
    await put('worship.habits', [for (final x in h) x.toJson()]);
  }

  Future<void> renameHabit(String id, String title) async {
    final h = [
      for (final x in habits())
        x.id == id ? Habit(id, title.trim(), builtin: x.builtin) : x,
    ];
    await put('worship.habits', [for (final x in h) x.toJson()]);
  }

  Future<void> deleteHabit(String id) async {
    final h = habits()..removeWhere((x) => x.id == id);
    await put('worship.habits', [for (final x in h) x.toJson()]);
  }

  Set<String> doneOn(DateTime day) => {
        for (final x in (map('worship.done')[dayKey(day)] as List? ?? const []))
          x as String,
      };

  Future<void> toggle(String id, DateTime day) async {
    final m = map('worship.done');
    final s = doneOn(day);
    if (!s.remove(id)) s.add(id);
    m[dayKey(day)] = s.toList();
    await put('worship.done', m);
  }

  /// Fraction of active habits completed on each of the [days] ending at [end].
  List<double> progress(DateTime end, int days) {
    final ids = {for (final h in habits()) h.id};
    return [
      for (var i = days - 1; i >= 0; i--)
        ids.isEmpty
            ? 0.0
            : doneOn(DateTime(end.year, end.month, end.day - i))
                    .where(ids.contains)
                    .length /
                ids.length,
    ];
  }
}

/// Settings, backup, export, wipe.
class SettingsRepo extends Repo {
  SettingsRepo(super.store);
  Map<String, dynamic> all() => map('settings');
  T get<T>(String key, T fallback) => (all()[key] as T?) ?? fallback;
  Future<void> set(String key, Object? value) async {
    final m = all();
    if (value == null) {
      m.remove(key);
    } else {
      m[key] = value;
    }
    await put('settings', m);
  }

  /// Every ZAD key as one JSON document (backup and export are the same file).
  String exportJson() => jsonEncode({
        'format': 'zad-backup',
        'schema': schemaVersion,
        'data': {
          for (final k in store.keys.where((k) => k.startsWith(_prefix)))
            k: store.read(k),
        },
      });

  /// Replaces all ZAD data with a backup. Validates first; throws FormatException
  /// and leaves existing data untouched when the file is not a ZAD backup.
  Future<void> importJson(String text) async {
    final Object? d;
    try {
      d = jsonDecode(text);
    } catch (_) {
      throw const FormatException('not JSON');
    }
    if (d is! Map || d['format'] != 'zad-backup' || d['data'] is! Map) {
      throw const FormatException('not a ZAD backup');
    }
    if ((d['schema'] as int? ?? 0) > schemaVersion) {
      throw const FormatException('backup is from a newer ZAD version');
    }
    final data = Map<String, dynamic>.from(d['data'] as Map);
    for (final e in data.entries) {
      if (!e.key.startsWith(_prefix) || e.value is! String) {
        throw const FormatException('bad entry');
      }
      try {
        jsonDecode(e.value as String);
      } catch (_) {
        throw FormatException('corrupt entry ${e.key}');
      }
    }
    await wipe();
    for (final e in data.entries) {
      await store.write(e.key, e.value as String);
    }
  }

  Future<void> wipe() async {
    for (final k in store.keys.where((k) => k.startsWith(_prefix)).toList()) {
      await store.delete(k);
    }
  }
}
