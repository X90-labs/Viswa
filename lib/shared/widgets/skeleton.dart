import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/layout/window_class.dart';

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reducedMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reducedMotion) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final double slide = _controller.value * 1.6 - 0.3;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (Rect bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const <Color>[
              AppColors.skeleton,
              AppColors.skeletonHighlight,
              AppColors.skeleton,
            ],
            stops: <double>[
              (slide - 0.3).clamp(0.0, 1.0),
              slide.clamp(0.0, 1.0),
              (slide + 0.3).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = AppRadius.md});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.skeleton,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(width: width, height: height),
    );
  }
}

class SkeletonChipRow extends StatelessWidget {
  const SkeletonChipRow({super.key, required this.widths});

  final List<double> widths;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < widths.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            SkeletonBox(height: AppSizes.chipHeight, width: widths[i], radius: AppRadius.pill),
          ],
        ],
      ),
    );
  }
}

class SkeletonFrame extends StatelessWidget {
  const SkeletonFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat konten',
      liveRegion: true,
      container: true,
      excludeSemantics: true,
      child: Shimmer(child: child),
    );
  }
}

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: const <Widget>[
          SkeletonBox(height: 32, width: 160),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 160, radius: AppRadius.xl),
          SizedBox(height: AppSpacing.xl),
          SkeletonBox(height: 20, width: 120),
          SizedBox(height: AppSpacing.md),
          SkeletonChipRow(widths: <double>[88, 104, 120]),
          SizedBox(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(child: SkeletonBox(height: 120, radius: AppRadius.lg)),
              SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonBox(height: 120, radius: AppRadius.lg)),
            ],
          ),
        ],
      ),
    );
  }
}

class LabSkeleton extends StatelessWidget {
  const LabSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: const <Widget>[
          SkeletonChipRow(widths: <double>[96, 112, 128, 120, 136]),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 240, radius: AppRadius.lg),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: AppSizes.buttonHeight),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 64),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 64),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(child: SkeletonBox(height: 88, radius: AppRadius.lg)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: SkeletonBox(height: 88, radius: AppRadius.lg)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: SkeletonBox(height: 88, radius: AppRadius.lg)),
            ],
          ),
        ],
      ),
    );
  }
}

class ReaderSkeleton extends StatelessWidget {
  const ReaderSkeleton({super.key, required this.aspectRatio});

  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: <Widget>[
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: const SkeletonBox(radius: AppRadius.md),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                SkeletonBox(width: AppSizes.touchMin, height: AppSizes.touchMin),
                SkeletonBox(width: 120, height: 24),
                SkeletonBox(width: AppSizes.touchMin, height: AppSizes.touchMin),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CardListSkeleton extends StatelessWidget {
  const CardListSkeleton({super.key, this.count = 4, this.cardHeight = 112});

  final int count;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: count,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: AppSpacing.md),
        itemBuilder: (BuildContext context, int index) =>
            SkeletonBox(height: cardHeight, radius: AppRadius.lg),
      ),
    );
  }
}

class QuestionSkeleton extends StatelessWidget {
  const QuestionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonFrame(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: const <Widget>[
          Row(
            children: <Widget>[
              SkeletonBox(height: 28, width: 64, radius: AppRadius.pill),
              SizedBox(width: AppSpacing.sm),
              SkeletonBox(height: 28, width: 112, radius: AppRadius.pill),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          SkeletonBox(height: 20),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 20),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 20, width: 220),
          SizedBox(height: AppSpacing.xl),
          SkeletonBox(height: AppSizes.optionMinHeight),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: AppSizes.optionMinHeight),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: AppSizes.optionMinHeight),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: AppSizes.optionMinHeight),
        ],
      ),
    );
  }
}
