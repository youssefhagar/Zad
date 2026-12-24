import 'package:test/test.dart';
import 'package:zad_core/zad_core.dart';

void main() {
  final day = DateTime(2026, 12, 9);

  test('bookmarks toggle and persist across repo instances', () async {
    final s = MemoryStore();
    expect(await QuranRepo(s).toggleBookmark(2, 255), isTrue);
    expect(QuranRepo(s).bookmarks(), ['2:255']);
    expect(await QuranRepo(s).toggleBookmark(2, 255), isFalse);
    expect(QuranRepo(s).bookmarks(), isEmpty);
  });

  test('reading progress: last page, per-day pages and khatmah', () async {
    final r = QuranRepo(MemoryStore());
    expect(r.hasLastPage, isFalse);
    await r.markRead(10, day);
    await r.markRead(11, day);
    await r.markRead(10, day);
    expect(r.lastPage, 10);
    expect(r.pagesReadOn(day), 2);
    expect(r.khatmahPagesRead, 2);
    expect(r.khatmahProgress, closeTo(2 / 604, 1e-9));
    for (var p = 1; p <= 604; p++) {
      await r.markRead(p, day);
    }
    expect(await r.completeKhatmahIfDone(), isTrue);
    expect(r.khatmahCount, 1);
    expect(r.khatmahPagesRead, 0);
  });

  test('last page can be set without counting as read', () async {
    final r = QuranRepo(MemoryStore());
    await r.setLastPage(300);
    expect(r.lastPage, 300);
    expect(r.khatmahPagesRead, 0);
    await r.setLastPage(9999);
    expect(r.lastPage, 604);
  });

  test('adhkar counter stops at target; favorites toggle', () async {
    final r = AdhkarRepo(MemoryStore());
    expect(await r.increment('x', 3, day), 1);
    await r.increment('x', 3, day);
    await r.increment('x', 3, day);
    expect(await r.increment('x', 3, day), 3);
    expect(r.done('x', day), 3);
    expect(r.done('x', DateTime(2026, 12, 10)), 0);
    await r.toggleFavorite('x');
    expect(r.favorites(), {'x'});
  });

  test('tasbeeh sessions: zero is not saved, totals per day', () async {
    final r = TasbeehRepo(MemoryStore());
    await r.saveSession(day, 'سبحان الله', 0, 33);
    await r.saveSession(day, 'سبحان الله', 33, 33);
    await r.saveSession(day, 'الحمد لله', 10, 33);
    expect(r.sessions().length, 2);
    expect(r.totalOn(day), 43);
  });

  test('fasting records and make-up tracking', () async {
    final r = FastingRepo(MemoryStore());
    await r.setMissed(3);
    await r.setFast(DateTime(2026, 12, 1), FastKind.makeup);
    await r.setFast(DateTime(2026, 12, 2), FastKind.voluntary);
    expect(r.makeupDone, 1);
    expect(r.makeupRemaining, 2);
    await r.setFast(DateTime(2026, 12, 1), null);
    expect(r.makeupRemaining, 3);
    await r.setMissed(-5);
    expect(r.missedRamadan, 0);
  });

  test(
    'worship tracker: defaults, toggle, custom habit, progress, delete',
    () async {
      final r = WorshipRepo(MemoryStore());
      expect(r.habits().length, 10);
      await r.toggle('fajr', day);
      await r.toggle('isha', day);
      expect(r.doneOn(day), {'fajr', 'isha'});
      await r.toggle('isha', day);
      expect(r.doneOn(day), {'fajr'});
      await r.addHabit('صدقة يومية');
      expect(r.habits().length, 11);
      expect(r.progress(day, 7).last, closeTo(1 / 11, 1e-9));
      expect(r.progress(day, 7).length, 7);
      await r.deleteHabit('fajr');
      expect(r.habits().length, 10);
      var threw = false;
      try {
        await r.addHabit('  ');
      } on ArgumentError {
        threw = true;
      }
      expect(threw, isTrue);
    },
  );

  test(
    'backup round trip restores everything; wipe removes everything',
    () async {
      final a = MemoryStore();
      await QuranRepo(a).toggleBookmark(1, 1);
      await WorshipRepo(a).toggle('fajr', day);
      await SettingsRepo(a).set('theme', 'dark');
      final backup = SettingsRepo(a).exportJson();
      final b = MemoryStore();
      await SettingsRepo(b).importJson(backup);
      expect(QuranRepo(b).bookmarks(), ['1:1']);
      expect(WorshipRepo(b).doneOn(day), {'fajr'});
      expect(SettingsRepo(b).get('theme', ''), 'dark');
      await SettingsRepo(b).wipe();
      expect(b.keys, isEmpty);
    },
  );

  test(
    'invalid or newer backups are rejected and existing data is kept',
    () async {
      final s = MemoryStore();
      await QuranRepo(s).toggleBookmark(3, 3);
      final repo = SettingsRepo(s);
      for (final bad in [
        'not json',
        '{"format":"other"}',
        '{"format":"zad-backup","schema":99,"data":{}}',
        '{"format":"zad-backup","schema":1,"data":{"zad.x":"{bad"}}',
      ]) {
        var threw = false;
        try {
          await repo.importJson(bad);
        } on FormatException {
          threw = true;
        }
        expect(threw, isTrue, reason: bad);
      }
      expect(QuranRepo(s).bookmarks(), ['3:3']);
    },
  );

  test('corrupt stored value does not crash a repository', () async {
    final s = MemoryStore();
    await s.write('zad.bookmarks', '{{{');
    expect(QuranRepo(s).bookmarks(), isEmpty);
  });
}
