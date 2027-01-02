import 'package:flutter/widgets.dart';

/// Shared spacing, sizing and shape tokens.
abstract final class AppSpacing {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
  static const section = 28.0;

  static const radiusSm = 12.0;
  static const radiusControl = 16.0;
  static const radiusCard = 20.0;
  static const radiusHero = 26.0;

  static const pagePadding = EdgeInsets.all(lg);
  static const cardPadding = EdgeInsets.all(lg);
  static const sectionGap = SizedBox(height: xxl);
  static const minTapTarget = 48.0;
}
