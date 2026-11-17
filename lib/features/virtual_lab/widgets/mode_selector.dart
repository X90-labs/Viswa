import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/focus_ring.dart';
import '../domain/experiment_mode.dart';

abstract final class ModeVisuals {
  static IconData icon(ExperimentMode mode, {required bool selected}) {
    switch (mode) {
      case ExperimentMode.intro:
        return selected ? Icons.graphic_eq_rounded : Icons.graphic_eq_outlined;
      case ExperimentMode.measure:
        return selected ? Icons.straighten_rounded : Icons.straighten_outlined;
      case ExperimentMode.twoSources:
        return selected ? Icons.join_inner_rounded : Icons.join_inner_outlined;
      case ExperimentMode.reflection:
        return selected ? Icons.flip_rounded : Icons.flip_outlined;
      case ExperimentMode.airPressure:
        return selected ? Icons.bubble_chart_rounded : Icons.bubble_chart_outlined;
    }
  }
}

class ModeSelector extends StatefulWidget {
  const ModeSelector({super.key, required this.selected, required this.onSelected});

  final ExperimentMode selected;
  final ValueChanged<ExperimentMode> onSelected;

  @override
  State<ModeSelector> createState() => _ModeSelectorState();
}

class _ModeSelectorState extends State<ModeSelector> {
  final Map<ExperimentMode, GlobalKey> _keys = <ExperimentMode, GlobalKey>{
    for (final ExperimentMode m in ExperimentMode.values) m: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _centerSelected(animate: false);
  }

  @override
  void didUpdateWidget(ModeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _centerSelected(animate: true);
  }

  void _centerSelected({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      final BuildContext? target = _keys[widget.selected]?.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: animate && !MediaQuery.disableAnimationsOf(context)
            ? AppMotion.normal
            : AppMotion.instant,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.touchMin,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < ExperimentMode.values.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Center(
                key: _keys[ExperimentMode.values[i]],
                child: ModeChip(
                  mode: ExperimentMode.values[i],
                  selected: ExperimentMode.values[i] == widget.selected,
                  onTap: () => widget.onSelected(ExperimentMode.values[i]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ModeChip extends StatelessWidget {
  const ModeChip({super.key, required this.mode, required this.selected, required this.onTap});

  final ExperimentMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected ? AppColors.white : AppColors.deep;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? 'Mode ${mode.label}, terpilih' : 'Mode ${mode.label}',
      excludeSemantics: true,
      onTap: onTap,
      child: FocusRing(
        radius: AppRadius.pill,
        child: Material(
          color: selected ? AppColors.deep : AppColors.ice,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      ModeVisuals.icon(mode, selected: selected),
                      size: AppSizes.iconSm,
                      color: foreground,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(mode.label, style: AppText.button.copyWith(color: foreground)),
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
