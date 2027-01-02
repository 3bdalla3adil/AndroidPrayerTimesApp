import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Material app bar with a restrained emerald-to-teal architectural surface.
class IslamicAppBar extends StatelessWidget implements PreferredSizeWidget {
  const IslamicAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.centerTitle = false,
  });

  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      title: title,
      actions: actions,
      leading: leading,
      centerTitle: centerTitle,
      backgroundColor: dark ? AppColors.darkSurface : AppColors.lightBackground,
      foregroundColor: dark ? AppColors.darkText : AppColors.lightText,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: (dark ? AppColors.goldMuted : AppColors.emerald)
              .withValues(alpha: .16),
        ),
      ),
    );
  }
}
