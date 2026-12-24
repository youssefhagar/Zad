import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_core/zad_core.dart';

import '../core/platform/compass_service.dart';
import '../core/platform/location_service.dart';
import '../core/platform/notification_service.dart';
import '../core/platform/zone_service.dart';
import 'strings.dart';

class Place {
  const Place(
    this.name,
    this.latitude,
    this.longitude, {
    this.tzName,
    this.fromGps = false,
  });
  final String name;
  final double latitude, longitude;

  /// IANA zone for manual cities; null = device zone (GPS).
  final String? tzName;
  final bool fromGps;

  Map<String, dynamic> toJson() => {
    'n': name,
    'la': latitude,
    'lo': longitude,
    'tz': tzName,
    'gps': fromGps,
  };
  static Place? fromJson(Object? j) {
    if (j is! Map) return null;
    return Place(
      j['n'] as String,
      (j['la'] as num).toDouble(),
      (j['lo'] as num).toDouble(),
      tzName: j['tz'] as String?,
      fromGps: j['gps'] == true,
    );
  }
}

/// Times of one day plus the zone offset needed to show them.
class DayTimes {
  const DayTimes(this.day, this.times, this.offset);
  final DateTime day;
  final PrayerTimes times;
  final Duration offset;

  /// Wall-clock value in the place's zone, for display only.
  DateTime local(Prayer p) {
    final t = times.at(p).add(offset);
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  /// Next prayer after [nowUtc] today, or null once Isha has passed.
  Prayer? next(DateTime nowUtc) => times.next(nowUtc);
}

typedef AssetLoader = Future<String> Function(String path);

/// Single source of truth for settings and repositories (ChangeNotifier).
class AppState extends ChangeNotifier {
  AppState._(
    this.store,
    this.notifications,
    this.location,
    this.compass,
    this._load,
  ) : settings = SettingsRepo(store),
      quranRepo = QuranRepo(store),
      adhkarRepo = AdhkarRepo(store),
      tasbeehRepo = TasbeehRepo(store),
      fastingRepo = FastingRepo(store),
      worshipRepo = WorshipRepo(store);

  /// Opens the app: loads settings and the small offline content set. The Quran
  /// (2.5 MB) is loaded lazily the first time it is needed.
  static Future<AppState> open(
    KeyValueStore store, {
    NotificationService? notifications,
    LocationService? location,
    CompassService? compass,
    AssetLoader? loadAsset,
  }) async {
    final s = AppState._(
      store,
      notifications ?? NotificationService(),
      location ?? LocationService(),
      compass ?? CompassService(),
      loadAsset ?? rootBundle.loadString,
    );
    s.adhkar = AdhkarLibrary.fromJson(
      jsonDecode(await s._load('assets/adhkar/adhkar.json'))
          as Map<String, dynamic>,
    );
    return s;
  }

  final KeyValueStore store;
  final NotificationService notifications;
  final LocationService location;
  final CompassService compass;
  final AssetLoader _load;
  final SettingsRepo settings;
  final QuranRepo quranRepo;
  final AdhkarRepo adhkarRepo;
  final TasbeehRepo tasbeehRepo;
  final FastingRepo fastingRepo;
  final WorshipRepo worshipRepo;
  late AdhkarLibrary adhkar;

  QuranData? _quran;
  Future<QuranData>? _quranLoading;
  Future<QuranData> loadQuran() => _quran != null
      ? Future.value(_quran)
      : _quranLoading ??= _load('assets/quran/hafs.json').then((t) {
          final q = QuranData.fromJson(jsonDecode(t) as Map<String, dynamic>);
          final problems = q.verifyIntegrity();
          if (problems.isNotEmpty) {
            _quranLoading = null;
            throw StateError(
              'Quran data failed integrity check: ${problems.join('; ')}',
            );
          }
          return _quran = q;
        });

  // ---------- general settings ----------
  bool get onboarded => settings.get<bool>('onboarded', false);
  Future<void> setOnboarded() => _set('onboarded', true);

  String get lang => settings.get<String>('lang', 'ar');
  Locale get locale => Locale(lang);
  Future<void> setLang(String v) => _set('lang', v);

  ThemeMode get themeMode => switch (settings.get<String>('theme', 'system')) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  Future<void> setTheme(ThemeMode m) => _set('theme', m.name);

  bool get use24h => settings.get<bool>('use24h', false);
  Future<void> setUse24h(bool v) => _set('use24h', v);
  bool get arabicDigits => settings.get<bool>('arabicDigits', true);
  Future<void> setArabicDigits(bool v) => _set('arabicDigits', v);
  Fmt fmt(BuildContext c) =>
      Fmt(c.isAr, arabicDigits: arabicDigits, use24h: use24h);

  Future<void> _set(String k, Object? v, {bool replan = false}) async {
    await settings.set(k, v);
    notifyListeners();
    if (replan) await reschedule();
  }

  // ---------- place and prayer ----------
  Place? get place => Place.fromJson(settings.all()['place']);
  Future<void> setPlace(Place? p) => _set('place', p?.toJson(), replan: true);

  PrayerSettings get prayerSettings {
    final adj = (settings.all()['adj'] as Map?) ?? const {};
    return PrayerSettings(
      method: CalcMethod.values.byName(
        settings.get<String>('method', 'egyptian'),
      ),
      madhab: Madhab.values.byName(settings.get<String>('madhab', 'shafi')),
      highLatitudeRule: settings.get<String?>('hlr', null) == null
          ? null
          : HighLatitudeRule.values.byName(
              settings.get<String>('hlr', 'middleOfTheNight'),
            ),
      adjustments: {
        for (final e in adj.entries)
          Prayer.values.byName(e.key as String): (e.value as num).toInt(),
      },
    );
  }

  Future<void> setMethod(CalcMethod m) => _set('method', m.name, replan: true);
  Future<void> setMadhab(Madhab m) => _set('madhab', m.name, replan: true);
  Future<void> setHighLatitudeRule(HighLatitudeRule? r) =>
      _set('hlr', r?.name, replan: true);
  Future<void> setAdjustment(Prayer p, int minutes) {
    final adj = Map<String, dynamic>.from(
      (settings.all()['adj'] as Map?) ?? const {},
    );
    adj[p.name] = minutes.clamp(-60, 60);
    return _set('adj', adj, replan: true);
  }

  Duration offsetAt(DateTime day) => ZoneService.offsetAt(place?.tzName, day);

  /// Calculated times for the calendar [day] at the chosen place; null if no place or polar edge case.
  DayTimes? timesFor(DateTime day) {
    final p = place;
    if (p == null) return null;
    try {
      final t = PrayerTimes.calculate(
        latitude: p.latitude,
        longitude: p.longitude,
        year: day.year,
        month: day.month,
        day: day.day,
        settings: prayerSettings,
      );
      return DayTimes(DateTime(day.year, day.month, day.day), t, offsetAt(day));
    } on PrayerCalculationException {
      return null;
    }
  }

  /// "Now" as wall-clock time in the place's zone (or device zone without a place).
  DateTime get nowAtPlace {
    final u = DateTime.now().toUtc();
    final t = u.add(offsetAt(DateTime.now()));
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  // ---------- Hijri ----------
  int get hijriAdjust => settings.get<int>('hijriAdj', 0);
  Future<void> setHijriAdjust(int d) =>
      _set('hijriAdj', d.clamp(-2, 2), replan: true);
  HijriDate hijriOf(DateTime d) =>
      HijriDate.fromGregorian(d, adjustmentDays: hijriAdjust);

  // ---------- fasting ----------
  FastingPreferences get fastingPrefs {
    final alt = settings.get<String?>('f.alt', null);
    final today = DateTime.now();
    final h = hijriOf(today);
    var shawwalDone = 0;
    if (h.month == 10) {
      for (final e in fastingRepo.records().entries) {
        if (e.value != FastKind.voluntary.name) continue;
        final d = DateTime.tryParse(e.key);
        if (d == null) continue;
        final hd = hijriOf(d);
        if (hd.year == h.year && hd.month == 10) shawwalDone++;
      }
    }
    return FastingPreferences(
      mondays: settings.get<bool>('f.mon', true),
      thursdays: settings.get<bool>('f.thu', true),
      whiteDays: settings.get<bool>('f.white', true),
      chosenMonthlyDays: {
        for (final d in (settings.all()['f.chosen'] as List?) ?? const [])
          (d as num).toInt(),
      },
      alternateDayStart: alt == null ? null : DateTime.tryParse(alt),
      shaban: settings.get<bool>('f.shaban', false),
      dhulHijjahFirstNine: settings.get<bool>('f.dhul9', true),
      shawwalSix: settings.get<bool>('f.shawwal', true),
      shawwalDaysCompleted: shawwalDone,
      hijriAdjustmentDays: hijriAdjust,
    );
  }

  FastingCalendarEngine get fasting => FastingCalendarEngine(fastingPrefs);
  Future<void> setFastFlag(String key, bool v) => _set(key, v, replan: true);
  Future<void> setChosenDays(Set<int> days) =>
      _set('f.chosen', (days.toList()..sort()), replan: true);
  Future<void> setAlternateStart(DateTime? d) =>
      _set('f.alt', d == null ? null : dayKey(d), replan: true);
  Future<void> fastingRecordChanged() async {
    notifyListeners();
    await reschedule();
  }

  // ---------- notifications ----------
  NotifConfig get notifConfig {
    final all = settings.all();
    Set<T> names<T extends Enum>(
      List<T> values,
      Object? raw,
      Set<T> fallback,
    ) => raw is List
        ? {
            for (final n in raw)
              if (values.any((v) => v.name == n)) values.byName(n as String),
          }
        : fallback;
    final mins = (all['n.min'] as Map?) ?? const {};
    return NotifConfig(
      enabled: names(NotifCategory.values, all['n.enabled'], const {}),
      prayers: names(Prayer.values, all['n.prayers'], const {
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      }),
      minutes: {
        for (final e in mins.entries)
          NotifCategory.values.byName(e.key as String): (e.value as num)
              .toInt(),
      },
      suhoorMinutesBeforeFajr: settings.get<int>('n.suhoor', 45),
      custom: [
        for (final c in (all['n.custom'] as List?) ?? const [])
          CustomReminder(
            c['id'] as String,
            c['t'] as String,
            c['h'] as int,
            c['m'] as int,
          ),
      ],
    );
  }

  Future<void> setNotifEnabled(NotifCategory c, bool on) {
    final s = {...notifConfig.enabled};
    on ? s.add(c) : s.remove(c);
    return _set('n.enabled', [for (final x in s) x.name], replan: true);
  }

  Future<void> setNotifPrayer(Prayer p, bool on) {
    final s = {...notifConfig.prayers};
    on ? s.add(p) : s.remove(p);
    return _set('n.prayers', [for (final x in s) x.name], replan: true);
  }

  Future<void> setNotifMinutes(NotifCategory c, int minutesOfDay) {
    final m = {
      for (final e in notifConfig.minutes.entries) e.key.name: e.value,
    };
    m[c.name] = minutesOfDay;
    return _set('n.min', m, replan: true);
  }

  Future<void> setSuhoorLead(int minutes) =>
      _set('n.suhoor', minutes.clamp(10, 180), replan: true);

  Future<void> addCustomReminder(String title, int hour, int minute) {
    final list = [
      for (final c in notifConfig.custom)
        {'id': c.id, 't': c.title, 'h': c.hour, 'm': c.minute},
      {
        'id': 'c${DateTime.now().microsecondsSinceEpoch}',
        't': title.trim(),
        'h': hour,
        'm': minute,
      },
    ];
    return _set('n.custom', list, replan: true);
  }

  Future<void> removeCustomReminder(String id) {
    final list = [
      for (final c in notifConfig.custom)
        if (c.id != id) {'id': c.id, 't': c.title, 'h': c.hour, 'm': c.minute},
    ];
    return _set('n.custom', list, replan: true);
  }

  String lastScheduleNote = '';

  /// Cancels and re-schedules everything the planner wants. Safe to call often.
  Future<void> reschedule() async {
    try {
      var cfg = notifConfig;
      if (cfg.enabled.isEmpty) {
        await notifications.cancelAll();
        lastScheduleNote = '';
        return;
      }
      final p = place;
      if (p == null) {
        // Without a place nothing that needs prayer times can be planned.
        cfg = NotifConfig(
          enabled: {...cfg.enabled}
            ..removeAll({
              NotifCategory.prayer,
              NotifCategory.suhoor,
              NotifCategory.iftar,
            }),
          prayers: cfg.prayers,
          minutes: cfg.minutes,
          suhoorMinutesBeforeFajr: cfg.suhoorMinutesBeforeFajr,
          custom: cfg.custom,
        );
      }
      final plan = NotificationPlanner.plan(
        nowLocal: nowAtPlace,
        latitude: p?.latitude ?? 0,
        longitude: p?.longitude ?? 0,
        utcOffsetOf: offsetAt,
        prayerSettings: prayerSettings,
        config: cfg,
        fasting: fasting,
        arabic: lang == 'ar',
      );
      final n = await notifications.replaceAll(plan);
      lastScheduleNote = '$n';
    } catch (e) {
      lastScheduleNote = 'error: $e';
    }
  }

  // ---------- data management ----------
  Future<void> eraseAll() async {
    await settings.wipe();
    await notifications.cancelAll();
    notifyListeners();
  }

  Future<void> restoreBackup(String json) async {
    await settings.importJson(json);
    notifyListeners();
    await reschedule();
  }

  void changed() => notifyListeners();
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'AppScope missing');
    return s!.notifier!;
  }
}

extension AppX on BuildContext {
  AppState get app => AppScope.of(this);
  Fmt get fmt => app.fmt(this);
}
