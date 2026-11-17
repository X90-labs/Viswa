import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/strings.dart';
import '../engine/audio_engine.dart';
import '../engine/experiment_controller.dart';

class AudioToggle extends StatelessWidget {
  const AudioToggle({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final bool supported = controller.supportsAudio;
        final AudioStatus status = controller.audioStatus;

        final String label;
        final Widget icon;
        final Color color;
        bool enabled = supported;
        if (!supported) {
          label = 'Tanpa suara';
          icon = const Icon(Icons.volume_off_rounded);
          color = AppColors.disabledText;
        } else {
          switch (status) {
            case AudioStatus.off:
              label = AppStrings.audioOff;
              icon = const Icon(Icons.volume_off_rounded);
              color = AppColors.deep;
            case AudioStatus.preparing:
              label = AppStrings.audioPreparing;
              icon = const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              );
              color = AppColors.textSecondary;
              enabled = false;
            case AudioStatus.on:
              label = AppStrings.audioOn;
              icon = const Icon(Icons.volume_up_rounded);
              color = AppColors.success;
            case AudioStatus.unsupported:
              label = 'Suara tidak tersedia';
              icon = const Icon(Icons.block_rounded);
              color = AppColors.warningText;
              enabled = false;
          }
        }

        return Semantics(
          button: true,
          toggled: supported && status == AudioStatus.on,
          enabled: enabled,
          label: supported ? 'Suara' : AppStrings.audioNotInMode,
          value: supported ? label : null,
          excludeSemantics: true,
          onTap: enabled ? controller.toggleAudio : null,
          child: OutlinedButton.icon(
            onPressed: enabled ? controller.toggleAudio : null,
            icon: icon,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label, style: AppText.button),
                if (supported && status == AudioStatus.on) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  const DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                    child: SizedBox(width: 8, height: 8),
                  ),
                ],
              ],
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(
                color: !enabled && status != AudioStatus.preparing
                    ? AppColors.disabledFill
                    : (status == AudioStatus.on ? AppColors.success : AppColors.primary),
                width: 1.5,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AudioNotice extends StatelessWidget {
  const AudioNotice({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        if (!controller.supportsAudio || controller.audioStatus != AudioStatus.unsupported) {
          return const SizedBox.shrink();
        }
        return Semantics(
          liveRegion: true,
          container: true,
          label: 'Peringatan: ${AppStrings.audioUnsupported}',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.warning_rounded, size: AppSizes.iconSm, color: AppColors.warning),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${AppStrings.audioUnsupported}. Simulasi visual tetap berjalan.',
                  style: AppText.caption.copyWith(color: AppColors.warningText),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
