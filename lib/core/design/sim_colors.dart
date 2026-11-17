import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class SimColors {
  static const canvas = Color(0xFFFAFCFE);
  static const grid = Color(0xFFE3ECF5);
  static const axis = Color(0xFF52677D);

  static const waveA = AppColors.primary;
  static const waveB = AppColors.deep;
  static const waveSum = AppColors.textPrimary;

  static const compression = AppColors.deep;
  static const compressionSoft = AppColors.primary;

  static const rarefaction = Color(0xFFC77D2E);
  static const rarefactionSoft = Color(0xFFF6E7C8);
  static const equilibrium = AppColors.white;

  static const constructive = AppColors.primary;
  static const destructive = Color(0xFFC77D2E);

  static const incident = AppColors.primary;
  static const reflected = AppColors.deep;
  static const boundary = AppColors.textPrimary;
  static const marker = AppColors.error;

  static const labelBackdrop = Color(0xD9FFFFFF);
}
