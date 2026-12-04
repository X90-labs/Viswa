import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/focus_ring.dart';

enum OptionVisual { idle, selected, correct, wrong, answerKey }

class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.letter,
    required this.text,
    required this.visual,
    required this.onTap,
    this.identifier,
  });

  final String letter;
  final String text;
  final OptionVisual visual;
  final VoidCallback? onTap;
  final String? identifier;

  Color get _background {
    switch (visual) {
      case OptionVisual.idle:
        return AppColors.white;
      case OptionVisual.selected:
        return AppColors.ice;
      case OptionVisual.correct:
      case OptionVisual.answerKey:
        return AppColors.successTint;
      case OptionVisual.wrong:
        return AppColors.errorTint;
    }
  }

  Color get _borderColor {
    switch (visual) {
      case OptionVisual.idle:
        return AppColors.borderStrong;
      case OptionVisual.selected:
        return AppColors.primary;
      case OptionVisual.correct:
      case OptionVisual.answerKey:
        return AppColors.success;
      case OptionVisual.wrong:
        return AppColors.error;
    }
  }

  double get _borderWidth => visual == OptionVisual.idle ? 1 : 2;

  IconData get _icon {
    switch (visual) {
      case OptionVisual.idle:
        return Icons.radio_button_unchecked_rounded;
      case OptionVisual.selected:
        return Icons.radio_button_checked_rounded;
      case OptionVisual.correct:
      case OptionVisual.answerKey:
        return Icons.check_circle_rounded;
      case OptionVisual.wrong:
        return Icons.cancel_rounded;
    }
  }

  Color get _iconColor {
    switch (visual) {
      case OptionVisual.idle:
        return AppColors.textSecondary;
      case OptionVisual.selected:
        return AppColors.deep;
      case OptionVisual.correct:
      case OptionVisual.answerKey:
        return AppColors.success;
      case OptionVisual.wrong:
        return AppColors.error;
    }
  }

  Color get _helperColor =>
      visual == OptionVisual.selected ? AppColors.deep : AppColors.textPrimary;

  String? get _helper {
    switch (visual) {
      case OptionVisual.idle:
        return null;
      case OptionVisual.selected:
        return 'Dipilih';
      case OptionVisual.correct:
        return 'Benar';
      case OptionVisual.wrong:
        return 'Kurang tepat';
      case OptionVisual.answerKey:
        return 'Jawaban benar';
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? helper = _helper;
    final BorderRadius radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked:
          visual == OptionVisual.selected ||
          visual == OptionVisual.correct ||
          visual == OptionVisual.wrong,
      enabled: onTap != null,
      identifier: identifier,
      label: 'Pilihan $letter. $text${helper == null ? '' : '. $helper'}',
      excludeSemantics: true,
      onTap: onTap,
      child: FocusRing(
        radius: AppRadius.md,
        child: Material(
          color: _background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: _borderColor, width: _borderWidth),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.optionMinHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: AppSizes.optionBadge,
                      height: AppSizes.optionBadge,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white,
                        border: Border.all(color: _borderColor, width: 1.5),
                      ),
                      child: Text(letter, style: AppText.button.copyWith(color: AppColors.deep)),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(text, style: AppText.bodyLarge),
                          if (helper != null)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.xxs),
                              child: Text(
                                helper,
                                style: AppText.caption.copyWith(
                                  color: _helperColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(_icon, color: _iconColor, size: AppSizes.iconMd),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
