import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../core/audio/sfx.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/strings.dart';
import 'semantic_id.dart';

class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final SfxController sfx = AppScope.of(context).sfx;
    return ListenableBuilder(
      listenable: sfx,
      builder: (BuildContext context, Widget? child) {
        final String label = sfx.enabled ? AppStrings.sfxOn : AppStrings.sfxOff;
        return SemanticId(
          Sid.soundToggle,
          child: Semantics(
            button: true,
            toggled: sfx.enabled,
            label: label,
            hint: AppStrings.sfxToggleHint,
            excludeSemantics: true,
            onTap: sfx.toggle,
            child: IconButton(
              tooltip: label,
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchMin,
                minHeight: AppSizes.touchMin,
              ),
              onPressed: () {
                sfx.toggle();
                if (sfx.enabled) sfx.play(SfxEvent.tap);
              },
              icon: Icon(
                sfx.enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                color: sfx.enabled ? AppColors.deep : AppColors.textSecondary,
              ),
            ),
          ),
        );
      },
    );
  }
}

class SoundSwitchTile extends StatelessWidget {
  const SoundSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final SfxController sfx = AppScope.of(context).sfx;
    return ListenableBuilder(
      listenable: sfx,
      builder: (BuildContext context, Widget? child) {
        return SemanticId(
          Sid.soundToggle,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: sfx.enabled,
            onChanged: (bool value) {
              sfx.setEnabled(value);
              if (value) sfx.play(SfxEvent.tap);
            },
            title: const Text('Efek suara', style: AppText.cardTitle),
            subtitle: Text(
              sfx.enabled ? AppStrings.sfxOn : AppStrings.sfxOff,
              style: AppText.caption,
            ),
            secondary: Icon(
              sfx.enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: AppColors.deep,
            ),
          ),
        );
      },
    );
  }
}
