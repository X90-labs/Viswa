import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppShadows {
  static const List<BoxShadow> level0 = <BoxShadow>[];

  static final List<BoxShadow> level1 = <BoxShadow>[
    BoxShadow(
      color: AppColors.deep.withValues(alpha: 0.08),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static final List<BoxShadow> level2 = <BoxShadow>[
    BoxShadow(
      color: AppColors.deep.withValues(alpha: 0.12),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static final List<BoxShadow> level3 = <BoxShadow>[
    BoxShadow(
      color: AppColors.deep.withValues(alpha: 0.16),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}
