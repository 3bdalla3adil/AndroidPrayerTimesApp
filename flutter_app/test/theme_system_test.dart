import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/core/theme/app_colors.dart';
import 'package:salawat_quran/services/theme_controller.dart';
import 'package:salawat_quran/theme/app_theme.dart';

double _contrast(Color foreground, Color background) {
  final values = [foreground.computeLuminance(), background.computeLuminance()]
    ..sort((a, b) => b.compareTo(a));
  return (values[0] + 0.05) / (values[1] + 0.05);
}

void main() {
  test('light and dark body text meet WCAG AA contrast on their surfaces', () {
    expect(
      _contrast(AppColors.lightText, AppColors.lightBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.lightSecondaryText, AppColors.lightBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.darkText, AppColors.darkBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.darkSecondaryText, AppColors.darkSurfaceVariant),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('filled emerald and gold surfaces use readable foreground colors', () {
    expect(
      _contrast(AppColors.onEmerald, AppColors.emerald),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.onGold, AppColors.gold),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('Material themes expose the expected light and dark brightness', () {
    expect(AppTheme.materialData.brightness, Brightness.light);
    expect(AppTheme.materialDarkData.brightness, Brightness.dark);
    expect(AppTheme.materialData.useMaterial3, isTrue);
    expect(AppTheme.materialDarkData.useMaterial3, isTrue);
  });

  test('manual theme preference resolves against system brightness', () {
    ThemeController.mode.value = ThemeMode.system;
    expect(
      ThemeController.resolveBrightness(Brightness.dark),
      Brightness.dark,
    );
    ThemeController.mode.value = ThemeMode.light;
    expect(
      ThemeController.resolveBrightness(Brightness.dark),
      Brightness.light,
    );
    ThemeController.mode.value = ThemeMode.dark;
    expect(
      ThemeController.resolveBrightness(Brightness.light),
      Brightness.dark,
    );
    ThemeController.mode.value = ThemeMode.system;
  });
}
