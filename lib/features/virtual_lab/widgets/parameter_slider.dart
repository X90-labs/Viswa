import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/format/number_format.dart';
import '../domain/parameter_range.dart';

class ParameterSlider extends StatelessWidget {
  const ParameterSlider({
    super.key,
    required this.label,
    required this.value,
    required this.range,
    required this.unit,
    required this.onChanged,
    this.symbol,
    this.spokenUnit,
    this.decimals = 0,
    this.enabled = true,
    this.unsetText,
  });

  final String label;
  final String? symbol;
  final double? value;
  final ParameterRange range;
  final String unit;
  final String? spokenUnit;
  final int decimals;
  final bool enabled;
  final String? unsetText;
  final ValueChanged<double> onChanged;

  String _format(double v) => decimals == 0 ? formatInteger(v) : formatFixed(v, decimals);

  @override
  Widget build(BuildContext context) {
    final double current = value ?? range.min;
    final String title = symbol == null ? label : '$label ($symbol)';
    final String valueText = value == null ? (unsetText ?? '—') : _format(current);
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: AppText.cardTitle.copyWith(
                      color: enabled ? AppColors.textPrimary : AppColors.disabledText,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  valueText,
                  style: AppText.measurementValue.copyWith(
                    color: enabled ? AppColors.deep : AppColors.disabledText,
                  ),
                ),
                if (value != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  Text(unit, style: AppText.measurementUnit),
                ],
              ],
            ),
          ),
          Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Kurangi $label',
                onPressed: enabled ? () => onChanged(current - range.step) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    label: label,
                    child: Slider(
                      value: current.clamp(range.min, range.max).toDouble(),
                      min: range.min,
                      max: range.max,
                      divisions: range.divisions,
                      semanticFormatterCallback: (double v) =>
                          '${_format(v)} ${spokenUnit ?? unit}',
                      onChanged: enabled ? (double v) => onChanged(range.snap(v)) : null,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tambah $label',
                onPressed: enabled ? () => onChanged(current + range.step) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.touchMin),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('${_format(range.min)} $unit', style: AppText.caption),
                  Text('${_format(range.max)} $unit', style: AppText.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
