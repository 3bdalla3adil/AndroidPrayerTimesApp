import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Reusable mihrab-inspired hero for the upcoming prayer.
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.remaining,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final String time;
  final String remaining;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$eyebrow. $title. $time. $remaining',
      child: Container(
        key: const ValueKey('next-prayer-card'),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.emerald, AppColors.emeraldDark],
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(36),
            bottom: Radius.circular(AppSpacing.radiusCard),
          ),
          border: Border.all(
            color: AppColors.goldMuted.withValues(alpha: .72),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDark.withValues(alpha: .16),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: 0,
              top: 0,
              child: Icon(
                Icons.auto_awesome,
                size: 76,
                color: AppColors.goldMuted.withValues(alpha: .10),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: const TextStyle(
                    color: AppColors.goldMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.onEmerald,
                              fontSize: 27,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: Color(0xFFE4EDE7),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      time,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: AppColors.goldMuted,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: AppColors.goldMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        remaining,
                        style: const TextStyle(
                          color: AppColors.onEmerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
