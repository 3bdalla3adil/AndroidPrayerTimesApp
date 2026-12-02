import 'dart:async';

import 'package:flutter/material.dart';

import '../data/quran_catalog.dart';
import '../models/app_preferences.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'quran_screen.dart';
import 'calendar_screen.dart';
import 'mushaf_reader_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.catalog,
    required this.preferences,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _refreshingReminders = false;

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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPrayerReminders());
    }
  }

  Future<void> _refreshPrayerReminders() async {
    final location = widget.preferences.location;
    if (_refreshingReminders ||
        !widget.preferences.remindersEnabled ||
        location == null) {
      return;
    }
    _refreshingReminders = true;
    try {
      await ReminderService.schedulePrayerReminders(
        location: location,
        method: widget.preferences.calculationMethod,
      );
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      _refreshingReminders = false;
    }
  }

  void _openMushaf([ReadingPosition? position]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MushafReaderScreen(
          catalog: widget.catalog,
          preferences: widget.preferences,
          initialPosition: position ?? widget.preferences.progress,
        ),
      ),
    );
  }

  void _openCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CalendarScreen(
          preferences: widget.preferences,
        ),
      ),
    );
  }

  List<Widget> get _pages => [
        HomeScreen(
          catalog: widget.catalog,
          preferences: widget.preferences,
          onOpenMushaf: _openMushaf,
          onOpenTab: (index) => setState(() => _selectedIndex = index),
          onOpenCalendar: _openCalendar,
        ),
        QuranScreen(
          catalog: widget.catalog,
          preferences: widget.preferences,
          onOpenMushaf: _openMushaf,
        ),
        PrayerScreen(
          preferences: widget.preferences,
          onOpenCalendar: _openCalendar,
        ),
        QiblaScreen(preferences: widget.preferences),
        MoreScreen(
          catalog: widget.catalog,
          preferences: widget.preferences,
          onOpenMushaf: _openMushaf,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Quran',
          ),
          NavigationDestination(
            icon: Icon(Icons.access_time_outlined),
            selectedIcon: Icon(Icons.access_time_filled_rounded),
            label: 'Prayer',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Qibla',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'More',
          ),
        ],
      ),
      backgroundColor: paper,
    );
  }
}
