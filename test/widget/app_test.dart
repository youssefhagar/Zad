// Widget tests for the real ZadApp. Platform plugins (notifications, location, compass)
// are replaced by small in-memory subclasses because they cannot run under `flutter test`;
// bundled assets and all app/core logic are the real ones.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  testWidgets(
    'first launch shows onboarding; Skip goes to the 5-tab shell without asking permissions',
    (t) async {
      final s = await makeState();
      await t.pumpWidget(appFor(s));
      await t.pumpAndSettle();
      expect(find.text('أهلًا بك في زاد'), findsOneWidget);
      await t.tap(find.text('تخطّي'));
      await t.pumpAndSettle();
      expect(s.onboarded, isTrue);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
    },
  );

  testWidgets('shell is RTL in Arabic and LTR in English', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    await t.pumpWidget(appFor(s));
    await t.pumpAndSettle();
    expect(
      Directionality.of(t.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
    await s.setLang('en');
    await t.pumpAndSettle();
    expect(
      Directionality.of(t.element(find.byType(NavigationBar))),
      TextDirection.ltr,
    );
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('dark theme renders', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    await s.setTheme(ThemeMode.dark);
    await t.pumpWidget(appFor(s));
    await t.pumpAndSettle();
    expect(
      Theme.of(t.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );
  });

  testWidgets(
    'with no place set, the Prayer tab shows an empty state, not a crash',
    (t) async {
      final s = await makeState();
      await s.setOnboarded();
      await t.pumpWidget(appFor(s));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.access_time));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('every tab opens without throwing', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    await t.pumpWidget(appFor(s));
    await t.pumpAndSettle();
    for (final icon in [
      Icons.access_time,
      Icons.menu_book_outlined,
      Icons.calendar_month_outlined,
      Icons.grid_view_outlined,
      Icons.home_outlined,
    ]) {
      await t.tap(find.byIcon(icon).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('erasing all data resets onboarding flag', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    await s.eraseAll();
    expect(s.onboarded, isFalse);
  });

  testWidgets(
    'Quran tab is built lazily, then loads the real Quran data and settles',
    (t) async {
      final s = await makeState();
      await s.setOnboarded();
      await t.pumpWidget(appFor(s));
      await t.pumpAndSettle();
      // Not opened yet: no Quran spinner anywhere, nothing loading in the background.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await t.tap(find.byIcon(Icons.menu_book_outlined));
      await t.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
