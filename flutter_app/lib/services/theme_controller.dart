import 'package:flutter/material.dart' show Brightness, ThemeMode;
import 'package:flutter/foundation.dart';

import 'storage_service.dart';

/// Persists the user's appearance preference while keeping System as default.
abstract final class ThemeController {
  static final ValueNotifier<ThemeMode> mode =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> load() async {
    final saved = await StorageService().loadThemeMode();
    mode.value = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static Future<void> setMode(ThemeMode value) async {
    mode.value = value;
    final stored = switch (value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await StorageService().saveThemeMode(stored);
  }

  static Brightness resolveBrightness(Brightness systemBrightness) =>
      mode.value == ThemeMode.system
          ? systemBrightness
          : mode.value == ThemeMode.dark
              ? Brightness.dark
              : Brightness.light;
}
