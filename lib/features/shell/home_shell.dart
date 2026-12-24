import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../calendar/calendar_screen.dart';
import '../home/home_screen.dart';
import '../more/more_screen.dart';
import '../prayer/prayer_screen.dart';
import '../quran/quran_screen.dart';

/// Five destinations; each tab keeps its state (IndexedStack).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  static const _tabs = <Widget>[
    HomeScreen(),
    PrayerScreen(),
    QuranScreen(),
    CalendarScreen(),
    MoreScreen(),
  ];

  int _index = 0;
  // Tabs are built the first time they are opened, so the Quran data is not parsed at start-up.
  final Set<int> _built = {0};

  static HomeShellState? of(BuildContext c) =>
      c.findAncestorStateOfType<HomeShellState>();
  void goTo(int i) => setState(() {
    _index = i;
    _built.add(i);
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            _built.contains(i) ? _tabs[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: goTo,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: context.tr('الرئيسية', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.access_time),
            selectedIcon: const Icon(Icons.access_time_filled),
            label: context.tr('الصلاة', 'Prayer'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: context.tr('القرآن', 'Quran'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: context.tr('التقويم', 'Calendar'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: context.tr('المزيد', 'More'),
          ),
        ],
      ),
    );
  }
}
