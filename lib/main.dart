import 'package:flutter/material.dart';

import 'app/app_state.dart';
import 'app/theme.dart';
import 'app/zad_app.dart';
import 'core/platform/prefs_store.dart';
import 'features/init/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

/// Runs real initialisation (preferences, offline content, notification channels)
/// behind the animated splash; shows a recovery screen with retry on failure.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  AppState? _state;
  Object? _error;
  bool _revealDone = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _error = null);
    try {
      final store = await PrefsStore.open();
      final s = await AppState.open(store);
      try {
        await s.notifications.init();
      } catch (_) {
        // Reminders are optional: a notification-plugin failure must not stop the app opening.
        // reschedule() below records the failure for the notification settings screen.
      }
      // Re-plan on every launch so reminders extend past the previous horizon.
      s.reschedule();
      if (mounted) setState(() => _state = s);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s != null && _revealDone) {
      return _Lifecycle(
        state: s,
        child: ZadApp(state: s),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: zadTheme(Brightness.dark),
      home: SplashScreen(
        ready: s != null,
        error: _error,
        onRetry: _init,
        onDone: () => setState(() => _revealDone = true),
      ),
    );
  }
}

/// Re-plans reminders when the app returns to the foreground (time zone or clock changes).
class _Lifecycle extends StatefulWidget {
  const _Lifecycle({required this.state, required this.child});
  final AppState state;
  final Widget child;
  @override
  State<_Lifecycle> createState() => _LifecycleState();
}

class _LifecycleState extends State<_Lifecycle> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.state.reschedule();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
