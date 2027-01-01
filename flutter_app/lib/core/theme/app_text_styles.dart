import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shared interface typography. Quran glyphs continue using the bundled
/// KFGQPC Uthmanic font configured by the Quran reader.
abstract final class AppTextStyles {
  static const display = TextStyle(
    fontSize: 30,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.lightText,
  );
  static const headline = TextStyle(
    fontSize: 24,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: AppColors.lightText,
  );
  static const title = TextStyle(
    fontSize: 19,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.lightText,
  );
  static const subtitle = TextStyle(
    fontSize: 16,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: AppColors.lightText,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.55,
    color: AppColors.lightText,
  );
  static const bodySmall = TextStyle(
    fontSize: 14,
    height: 1.5,
    color: AppColors.lightSecondaryText,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.45,
    color: AppColors.lightSecondaryText,
  );

  static const darkDisplay = TextStyle(
    fontSize: 30,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.darkText,
  );
  static const darkHeadline = TextStyle(
    fontSize: 24,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: AppColors.darkText,
  );
  static const darkTitle = TextStyle(
    fontSize: 19,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.darkText,
  );
  static const darkSubtitle = TextStyle(
    fontSize: 16,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: AppColors.darkText,
  );
  static const darkBody = TextStyle(
    fontSize: 16,
    height: 1.55,
    color: AppColors.darkText,
  );
  static const darkBodySmall = TextStyle(
    fontSize: 14,
    height: 1.5,
    color: AppColors.darkSecondaryText,
  );
  static const darkCaption = TextStyle(
    fontSize: 12,
    height: 1.45,
    color: AppColors.darkSecondaryText,
  );
}
