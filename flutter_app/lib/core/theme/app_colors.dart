import 'package:flutter/material.dart';

/// Central semantic palette for the Salawat Islamic design system.
abstract final class AppColors {
  // Light surfaces and content.
  static const lightBackground = Color(0xFFFAF6EE);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceVariant = Color(0xFFF0EADF);
  static const lightText = Color(0xFF1C2420);
  static const lightSecondaryText = Color(0xFF53635A);
  static const lightOutline = Color(0xFFD8D0C1);

  // Dark surfaces and content.
  static const darkBackground = Color(0xFF0A1512);
  static const darkSurface = Color(0xFF101B17);
  static const darkSurfaceVariant = Color(0xFF14231D);
  static const darkText = Color(0xFFF1EBDD);
  static const darkSecondaryText = Color(0xFFB9C5BC);
  static const darkOutline = Color(0xFF43564B);

  // Shared brand colors.
  static const emerald = Color(0xFF0B4F3A);
  static const emeraldLight = Color(0xFF176B52);
  static const emeraldDark = Color(0xFF073B2C);
  static const gold = Color(0xFFC9A227);
  static const goldMuted = Color(0xFFD8BC78);
  static const parchment = Color(0xFFFAF6EE);

  // High-contrast content colors for filled brand surfaces.
  static const onEmerald = Color(0xFFFFFFFF);
  static const onGold = Color(0xFF1C2420);
}
