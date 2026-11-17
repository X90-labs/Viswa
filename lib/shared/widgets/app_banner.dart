import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';

enum BannerKind {
  info(AppColors.ice, AppColors.deep, AppColors.textPrimary, Icons.info_rounded, 'Info'),
  success(
    AppColors.successTint,
    AppColors.success,
    AppColors.textPrimary,
    Icons.check_circle_rounded,
    'Berhasil',
  ),
  warning(
    AppColors.warningTint,
    AppColors.warning,
    AppColors.warningText,
    Icons.warning_rounded,
    'Peringatan',
  ),
  error(
    AppColors.errorTint,
    AppColors.error,
    AppColors.textPrimary,
    Icons.error_rounded,
    'Kesalahan',
  );

  const BannerKind(this.background, this.iconColor, this.textColor, this.icon, this.label);

  final Color background;
  final Color iconColor;
  final Color textColor;
  final IconData icon;
  final String label;
}

class AppBanner extends StatelessWidget {
  const AppBanner({super.key, required this.kind, required this.message, this.onDismiss});

  final BannerKind kind;
  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      label: '${kind.label}: $message',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: kind.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Icon(kind.icon, color: kind.iconColor, size: AppSizes.iconMd),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(message, style: AppText.body.copyWith(color: kind.textColor)),
              ),
              if (onDismiss != null)
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
