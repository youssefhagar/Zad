// Widget tests for the real ZadApp. Platform plugins (notifications, location, compass)
// are replaced by small in-memory subclasses because they cannot run under `flutter test`;
// bundled assets and all app/core logic are the real ones.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zad/core/widgets/zad_widgets.dart';

import 'harness.dart';

/// Opens bottom-navigation destination [index] (0 Home, 1 Prayer, 2 Quran, 3 Calendar, 4 More).
Future<void> tapTab(WidgetTester t, int index) async {
  await t.tap(find.byType(NavigationDestination).at(index));
  await t.pumpAndSettle();
}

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
      await tapTab(t, 1);
      expect(t.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets('every tab opens without throwing', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    await t.pumpWidget(appFor(s));
    await t.pumpAndSettle();
    for (final i in [1, 2, 3, 4, 0]) {
      await tapTab(t, i);
      expect(t.takeException(), isNull, reason: 'tab $i');
    }
  });

  testWidgets('erasing all data resets onboarding flag', (t) async {
    final s = await makeState();
    await s.setOnboarded();
    expect(s.onboarded, isTrue);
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
      // Not opened yet: the Quran loading state does not exist.
      expect(find.byType(LoadingState), findsNothing);
      expect(find.text('السور'), findsNothing);
      await tapTab(t, 2);
      expect(find.byType(LoadingState), findsNothing);
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('السور'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
