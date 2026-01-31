import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import 'tabs/studio_tab.dart';
import 'tabs/explore_tab.dart';
import 'tabs/history_tab.dart';
import 'tabs/settings_tab.dart';

class StudioRoot extends StatefulWidget {
  const StudioRoot({super.key});

  @override
  State<StudioRoot> createState() => _StudioRootState();
}

class _StudioRootState extends State<StudioRoot> {
  int _currentIndex = 0;

  final _screens = const [
    StudioTab(),
    ExploreTab(),
    HistoryTab(),
    SettingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
          color: AppTheme.background,
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor: AppTheme.glass().color,
            labelTextStyle: MaterialStateProperty.all(
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            selectedIndex: _currentIndex,
            height: 65,
            onDestinationSelected: (i) {
              setState(() => _currentIndex = i);
              HapticFeedback.selectionClick();
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.create_outlined),
                selectedIcon: Icon(Icons.create),
                label: 'Studio',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history_rounded),
                label: 'History',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
