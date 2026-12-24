# Architecture

Two layers:

1. `packages/zad_core` — pure Dart, no Flutter, no dependencies. All logic that must be correct: `HijriDate`, `FastingCalendarEngine`, prayer calculation (`PrayerTimes`, port of Adhan), `qiblaBearing`, `QuranData`, `AdhkarLibrary`, repositories over an abstract `KeyValueStore`, and `NotificationPlanner`. Testable with `dart test`.
2. `lib/` — Flutter UI and platform adapters.
   - `app/`: theme, strings (`context.tr(ar, en)`), `AppState` (a `ChangeNotifier`) exposed through `AppScope` (`InheritedNotifier`).
   - `core/platform/`: thin adapters for SharedPreferences, time zones, location, compass, local notifications.
   - `core/widgets/`: shared widgets.
   - `features/*`: one folder per screen group. Navigation: `IndexedStack` with five tabs plus the Navigator.

Data flow: UI → `AppState` → repositories → `KeyValueStore` (JSON in SharedPreferences). Notifications: `AppState.reschedule()` → `NotificationPlanner.plan()` (pure) → `NotificationService.replaceAll()`.

## Deviations from the requested stack (honest list)
| Requested | Used | Why |
|---|---|---|
| Riverpod, GoRouter | ChangeNotifier + InheritedNotifier, Navigator | Current versions could not be resolved/verified in the authoring environment. |
| Drift/SQLite | JSON documents in SharedPreferences behind `KeyValueStore` | Drift needs code generation that could not be run. Data is small; the interface allows swapping. No schema migrations exist yet (documents are versioned by key). |
| ARB / gen-l10n | Inline `context.tr('ar','en')` | Simplicity; no generator available. |
| Workmanager | Reminders planned 14 days ahead; re-planned at launch and on resume | Avoids background plugin; reminders lapse after 14 days without opening the app. |
| File-based backup | Backup/restore via clipboard JSON | No file-picker plugin verified. |
| `package:material_ui` | `package:flutter/material.dart` (deprecated in Flutter 3.50, still works) | Not resolvable here. |
