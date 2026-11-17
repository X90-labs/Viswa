import 'package:flutter/material.dart';

import '../../core/assets.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/layout/window_class.dart';
import '../../core/strings.dart';

const double viswaLogoAspectRatio = 1491 / 1055;
const double unesaLogoAspectRatio = 1.0;

class _AssetLogo extends StatelessWidget {
  const _AssetLogo({
    required this.asset,
    required this.aspectRatio,
    required this.height,
    required this.semanticLabel,
    required this.fallbackText,
    required this.fallbackStyle,
  }) : assert(height >= AppSizes.logoMin);

  final String asset;
  final double aspectRatio;
  final double height;
  final String semanticLabel;
  final String fallbackText;
  final TextStyle fallbackStyle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: height * aspectRatio),
        child: Image.asset(
          asset,
          height: height,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          frameBuilder:
              (BuildContext context, Widget child, int? frame, bool wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: AppMotion.resolve(
                    AppMotion.normal,
                    reducedMotion: context.reducedMotion,
                  ),
                  child: child,
                );
              },
          errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
            debugPrint('Aset logo tidak dapat dimuat ($asset): $error');
            return SizedBox(
              height: height,
              child: Center(child: Text(fallbackText, style: fallbackStyle)),
            );
          },
        ),
      ),
    );
  }
}

class ViswaLogo extends StatelessWidget {
  const ViswaLogo({super.key, this.height = AppSizes.logoHeader});

  final double height;

  @override
  Widget build(BuildContext context) => _AssetLogo(
    asset: AppAssets.logo,
    aspectRatio: viswaLogoAspectRatio,
    height: height,
    semanticLabel: 'Logo VISWA',
    fallbackText: AppStrings.appName,
    fallbackStyle: AppText.wordmark,
  );
}

class UnesaLogo extends StatelessWidget {
  const UnesaLogo({super.key, this.height = AppSizes.logoHeader});

  final double height;

  @override
  Widget build(BuildContext context) => _AssetLogo(
    asset: AppAssets.logoUnesa,
    aspectRatio: unesaLogoAspectRatio,
    height: height,
    semanticLabel: 'Logo ${AppStrings.universityName}',
    fallbackText: 'UNESA',
    fallbackStyle: AppText.sectionTitle.copyWith(color: AppColors.textSecondary),
  );
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.height = AppSizes.logoHeader});

  final double height;

  @override
  Widget build(BuildContext context) {
    final double gap = height >= 64 ? AppSpacing.lg : AppSpacing.md;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          UnesaLogo(height: height),
          SizedBox(width: gap),
          ExcludeSemantics(
            child: SizedBox(
              width: 1,
              height: height * 0.7,
              child: const ColoredBox(color: AppColors.border),
            ),
          ),
          SizedBox(width: gap),
          ViswaLogo(height: height),
        ],
      ),
    );
  }
}
