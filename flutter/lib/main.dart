import 'package:flutter/material.dart';

import 'data/quran_catalog.dart';
import 'models/app_preferences.dart';
import 'screens/app_shell.dart';
import 'services/reminder_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final catalog = await QuranCatalog.load();
  final preferences = AppPreferences();
  await preferences.load();
  await ReminderService.initialize();

  runApp(QuranMajeedApp(catalog: catalog, preferences: preferences));
}

class QuranMajeedApp extends StatelessWidget {
  const QuranMajeedApp({
    required this.catalog,
    required this.preferences,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quran Majeed',
      debugShowCheckedModeBanner: false,
      theme: buildQuranTheme(),
      home: AppShell(catalog: catalog, preferences: preferences),
    );
  }
}