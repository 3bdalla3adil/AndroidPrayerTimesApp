import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Quiet ornamental divider: a small gold diamond between hairline rules.
class IslamicDivider extends StatelessWidget {
  const IslamicDivider({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Divider(color: line, height: 1)),
          const SizedBox(width: AppSpacing.md),
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.gold,
                shape: BoxShape.rectangle,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Divider(color: line, height: 1)),
        ],
      ),
    );
  }
}
