import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/design/app_theme.dart';
import '../../../core/strings.dart';
import '../engine/experiment_controller.dart';
import '../engine/simulation_clock.dart';
import 'audio_toggle.dart';

class PlaybackBar extends StatelessWidget {
  const PlaybackBar({super.key, required this.controller});

  final ExperimentController controller;

  String _speedLabel(double speed) {
    if (speed == 1) return '1×';
    return '${speed.toString().replaceAll('.', ',')}×';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final bool running = controller.isRunning;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: controller.togglePlay,
                  icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(running ? AppStrings.pause : AppStrings.play),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(running ? 112 : 128, AppSizes.buttonHeightLarge),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: controller.reset,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text(AppStrings.reset),
                  style: AppButtons.tonal(),
                ),
                IconButton.filledTonal(
                  onPressed: controller.canStep ? controller.step : null,
                  tooltip: 'Langkah seperempat periode (T/4) saat dijeda',
                  icon: const Icon(Icons.skip_next_rounded),
                  style: AppButtons.tonal(),
                ),
                AudioToggle(controller: controller),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                const Text label = Text('Kecepatan animasi', style: AppText.caption);
                final Widget speeds = SegmentedButton<double>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<double>>[
                    for (final double speed in SimulationClock.speedOptions)
                      ButtonSegment<double>(
                        value: speed,
                        label: Text(_speedLabel(speed), maxLines: 1, softWrap: false),
                        tooltip: 'Kecepatan animasi ${_speedLabel(speed)}',
                      ),
                  ],
                  selected: <double>{controller.clock.speedMultiplier},
                  onSelectionChanged: (Set<double> value) => controller.setSpeed(value.single),
                );
                if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(340)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      label,
                      const SizedBox(height: AppSpacing.xs),
                      speeds,
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    label,
                    const SizedBox(width: AppSpacing.md),
                    Flexible(child: speeds),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AudioNotice(controller: controller),
            if (controller.notice != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              _NoticeBar(message: controller.notice!, onDismiss: controller.dismissNotice),
            ],
          ],
        );
      },
    );
  }
}

class _NoticeBar extends StatelessWidget {
  const _NoticeBar({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      label: 'Info: $message',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ice,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: Row(
            children: <Widget>[
              const Icon(Icons.info_rounded, size: AppSizes.iconMd, color: AppColors.deep),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(message, style: AppText.body)),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Tutup info',
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
