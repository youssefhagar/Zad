import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/shell/home_shell.dart';
import '../features/onboarding/onboarding_screen.dart';
import 'app_state.dart';
import 'theme.dart';

class ZadApp extends StatelessWidget {
  const ZadApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(
        builder: (context) {
          final app = AppScope.of(context);
          return MaterialApp(
            title: 'زاد',
            debugShowCheckedModeBanner: false,
            theme: zadTheme(Brightness.light),
            darkTheme: zadTheme(Brightness.dark),
            themeMode: app.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 300),
            locale: app.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: app.onboarded ? const HomeShell() : const OnboardingScreen(),
          );
        },
      ),
    );
  }
}
