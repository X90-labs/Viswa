import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/strings.dart';
import '../engine/experiment_controller.dart';

class CanvasBadge extends StatelessWidget {
  const CanvasBadge({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final bool running = controller.isRunning;
        final String factor = controller.clock.slowdownFactor.round().toString();
        return Semantics(
          container: true,
          label: '${running ? 'Berjalan' : 'Dijeda'}. Animasi diperlambat ×$factor',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        running ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        size: AppSizes.iconSm,
                        color: AppColors.deep,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        running ? 'Berjalan' : 'Dijeda',
                        style: AppText.caption.copyWith(
                          color: AppColors.deep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Animasi diperlambat ×$factor',
                    style: AppText.caption.copyWith(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class CanvasFrame extends StatelessWidget {
  const CanvasFrame({
    super.key,
    required this.controller,
    required this.summary,
    required this.child,
    this.errorMessage,
  });

  final ExperimentController controller;
  final String summary;
  final Widget child;
  final String? errorMessage;

  static const EdgeInsets _stripPadding = EdgeInsets.fromLTRB(
    AppSpacing.sm,
    AppSpacing.sm,
    AppSpacing.sm,
    AppSpacing.xs,
  );

  static double statusStripHeight(BuildContext context) {
    final double line =
        MediaQuery.textScalerOf(context).scale(AppText.caption.fontSize!) * AppText.caption.height!;
    final double row = line > AppSizes.iconSm ? line : AppSizes.iconSm;
    return _stripPadding.vertical + row + AppSpacing.xs * 2 + 2;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: summary,
      image: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: _stripPadding,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CanvasBadge(controller: controller),
                ),
              ),
              Expanded(
                child: RepaintBoundary(child: ExcludeSemantics(child: child)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CanvasErrorPanel extends StatelessWidget {
  const CanvasErrorPanel({super.key, required this.onRetry, this.detail});

  final VoidCallback onRetry;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_rounded, color: AppColors.error, size: 40),
              const SizedBox(height: AppSpacing.sm),
              const Text('Kanvas tidak dapat digambar', style: AppText.cardTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                detail ?? AppStrings.genericError,
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Muat ulang mode'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuardedPainter extends CustomPainter {
  _GuardedPainter({required this.inner, required this.onError, required super.repaint});

  final CustomPainter inner;
  final void Function(Object error, StackTrace stackTrace) onError;

  @override
  void paint(Canvas canvas, Size size) {
    final int saveCount = canvas.getSaveCount();
    try {
      inner.paint(canvas, size);
    } catch (error, stackTrace) {
      canvas.restoreToCount(saveCount);
      onError(error, stackTrace);
    }
  }

  @override
  bool shouldRepaint(_GuardedPainter oldDelegate) => inner.shouldRepaint(oldDelegate.inner);
}

class GuardedCanvas extends StatefulWidget {
  const GuardedCanvas({super.key, required this.painter, this.repaint});

  final CustomPainter painter;
  final Listenable? repaint;

  @override
  State<GuardedCanvas> createState() => _GuardedCanvasState();
}

class _GuardedCanvasState extends State<GuardedCanvas> {
  Object? _error;

  void _report(Object error, StackTrace stackTrace) {
    if (_error != null) return;
    debugPrint('Kanvas gagal digambar: $error\n$stackTrace');
    scheduleMicrotask(() {
      if (mounted) setState(() => _error = error);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return CanvasErrorPanel(detail: '$_error', onRetry: () => setState(() => _error = null));
    }
    return CustomPaint(
      painter: _GuardedPainter(inner: widget.painter, onError: _report, repaint: widget.repaint),
      size: Size.infinite,
    );
  }
}
