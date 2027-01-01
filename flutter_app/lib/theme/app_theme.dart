import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' as material;

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';

/// Compatibility facade for existing screens while the shared design system
/// is adopted incrementally. New UI should consume core/theme tokens directly.
class AppTheme {
  const AppTheme._();

  static const midnightGreen = AppColors.darkBackground;
  static const deepEmerald = AppColors.emerald;
  static const emerald = AppColors.emerald;
  static const emeraldLight = AppColors.emeraldLight;
  static const softMint = AppColors.lightSurfaceVariant;
  static const antiqueGold = AppColors.gold;
  static const goldHighlight = AppColors.goldMuted;
  static const warmMuted = AppColors.lightOutline;
  static const warmIvory = AppColors.parchment;
  static const parchment = AppColors.parchment;
  static const darkSurface = AppColors.darkSurface;
  static const darkCard = AppColors.darkSurfaceVariant;
  static const darkText = AppColors.darkText;

  static const space1 = AppSpacing.xs;
  static const space2 = AppSpacing.sm;
  static const space3 = AppSpacing.md;
  static const space4 = AppSpacing.lg;
  static const space5 = AppSpacing.xl;
  static const space6 = AppSpacing.xxl;
  static const space7 = AppSpacing.xxxl;

  static const radiusSmall = AppSpacing.radiusSm;
  static const radiusControl = AppSpacing.radiusControl;
  static const radiusCard = AppSpacing.radiusCard;
  static const radiusHero = AppSpacing.radiusHero;

  static const screenPadding = AppSpacing.pagePadding;
  static const sectionSpacing = AppSpacing.sectionGap;
  static const cardPadding = AppSpacing.cardPadding;

  static const headingStyle = AppTextStyles.headline;
  static const bodyStyle = AppTextStyles.body;
  static const supportingStyle = AppTextStyles.bodySmall;

  static const groupedBackground = CupertinoDynamicColor.withBrightness(
    color: AppColors.lightBackground,
    darkColor: AppColors.darkBackground,
  );
  static const barBackground = CupertinoDynamicColor.withBrightness(
    color: AppColors.lightBackground,
    darkColor: AppColors.darkSurface,
  );
  static const cardBackground = CupertinoDynamicColor.withBrightness(
    color: AppColors.lightSurface,
    darkColor: AppColors.darkSurfaceVariant,
  );
  static const subtleAccent = CupertinoDynamicColor.withBrightness(
    color: AppColors.lightSurfaceVariant,
    darkColor: Color(0xFF1C342A),
  );
  static const iconTint = CupertinoDynamicColor.withBrightness(
    color: AppColors.emerald,
    darkColor: AppColors.goldMuted,
  );
  static const mutedText = CupertinoDynamicColor.withBrightness(
    color: AppColors.lightSecondaryText,
    darkColor: AppColors.darkSecondaryText,
  );

  static material.ThemeData get materialData => _materialTheme(
        brightness: material.Brightness.light,
      );

  static material.ThemeData get materialDarkData => _materialTheme(
        brightness: material.Brightness.dark,
      );

  static material.ThemeData _materialTheme({
    required material.Brightness brightness,
  }) {
    final dark = brightness == material.Brightness.dark;
    final background = dark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = dark ? AppColors.darkSurfaceVariant : AppColors.lightSurface;
    final foreground = dark ? AppColors.darkText : AppColors.lightText;
    final secondary = dark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;
    final primary = dark ? AppColors.goldMuted : AppColors.emerald;
    final onPrimary = dark ? AppColors.darkBackground : AppColors.onEmerald;
    final outline = dark ? AppColors.darkOutline : AppColors.lightOutline;

    return material.ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: material.ColorScheme.fromSeed(
        seedColor: AppColors.emerald,
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        secondary: AppColors.gold,
        onSecondary: AppColors.onGold,
        surface: surface,
        onSurface: foreground,
        outline: outline,
      ),
      visualDensity: material.VisualDensity.standard,
      textTheme: material.TextTheme(
        displaySmall: dark ? AppTextStyles.darkDisplay : AppTextStyles.display,
        headlineSmall: dark ? AppTextStyles.darkHeadline : AppTextStyles.headline,
        titleLarge: dark ? AppTextStyles.darkTitle : AppTextStyles.title,
        titleMedium: dark ? AppTextStyles.darkSubtitle : AppTextStyles.subtitle,
        bodyLarge: dark ? AppTextStyles.darkBody : AppTextStyles.body,
        bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: foreground),
        bodySmall: TextStyle(fontSize: 12, height: 1.45, color: secondary),
      ),
      iconTheme: material.IconThemeData(color: primary, size: 22),
      primaryIconTheme: material.IconThemeData(color: onPrimary, size: 22),
      appBarTheme: material.AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: dark ? AppColors.darkSurface : AppColors.lightBackground,
        foregroundColor: foreground,
        surfaceTintColor: material.Colors.transparent,
      ),
      cardTheme: material.CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(color: outline.withValues(alpha: .65)),
        ),
      ),
      listTileTheme: material.ListTileThemeData(
        iconColor: primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        minLeadingWidth: 28,
        textColor: foreground,
      ),
      navigationBarTheme: material.NavigationBarThemeData(
        backgroundColor: dark ? AppColors.darkSurface : AppColors.lightSurface,
        indicatorColor: dark
            ? AppColors.emeraldDark
            : AppColors.lightSurfaceVariant,
        labelBehavior: material.NavigationDestinationLabelBehavior.alwaysShow,
      ),
      dividerTheme: material.DividerThemeData(
        color: outline.withValues(alpha: .65),
        thickness: 0.7,
        space: 1,
      ),
      inputDecorationTheme: material.InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: _inputBorder(outline),
        enabledBorder: _inputBorder(outline),
        focusedBorder: _inputBorder(primary, width: 1.6),
      ),
      outlinedButtonTheme: material.OutlinedButtonThemeData(
        style: material.OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
          ),
        ),
      ),
      textButtonTheme: material.TextButtonThemeData(
        style: material.TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
          ),
        ),
      ),
      filledButtonTheme: material.FilledButtonThemeData(
        style: material.FilledButton.styleFrom(
          backgroundColor: AppColors.emerald,
          foregroundColor: AppColors.onEmerald,
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
          ),
        ),
      ),
    );
  }

  static material.OutlineInputBorder _inputBorder(
    Color color, {
    double width = 1,
  }) =>
      material.OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
        borderSide: BorderSide(color: color, width: width),
      );

  static CupertinoThemeData get data => dataFor(Brightness.light);

  static CupertinoThemeData dataFor(Brightness brightness) => CupertinoThemeData(
        brightness: brightness,
        primaryColor: brightness == Brightness.dark
            ? AppColors.goldMuted
            : AppColors.emerald,
        primaryContrastingColor: brightness == Brightness.dark
            ? AppColors.darkBackground
            : AppColors.onEmerald,
        scaffoldBackgroundColor: groupedBackground,
        barBackgroundColor: barBackground,
        textTheme: CupertinoTextThemeData(
          primaryColor: brightness == Brightness.dark
              ? AppColors.goldMuted
              : AppColors.emerald,
          textStyle: const TextStyle(
            fontSize: 16,
            color: CupertinoColors.label,
            height: 1.5,
          ),
          navTitleTextStyle: const TextStyle(
            inherit: false,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: CupertinoColors.label,
          ),
          navLargeTitleTextStyle: const TextStyle(
            inherit: false,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: CupertinoColors.label,
          ),
          actionTextStyle: TextStyle(
            inherit: false,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: brightness == Brightness.dark
                ? AppColors.goldMuted
                : AppColors.emerald,
          ),
          tabLabelTextStyle: const TextStyle(
            inherit: false,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: CupertinoColors.secondaryLabel,
          ),
        ),
      );
}
