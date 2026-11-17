import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/strings.dart';

enum ReadoutKind {
  configured(AppStrings.configured, Icons.tune_rounded),
  calculated(AppStrings.calculated, Icons.calculate_rounded),
  observed(AppStrings.observed, Icons.ads_click_rounded);

  const ReadoutKind(this.title, this.icon);

  final String title;
  final IconData icon;
}

class ReadoutItem {
  const ReadoutItem({
    required this.label,
    required this.value,
    this.unit,
    this.uncertainty,
    this.formula,
    this.leading,
  });

  final String label;
  final String value;
  final String? unit;
  final String? uncertainty;
  final String? formula;
  final IconData? leading;

  String get spoken {
    final StringBuffer buffer = StringBuffer('$label: $value');
    if (unit != null) buffer.write(' $unit');
    if (uncertainty != null) buffer.write(', ketidakpastian ± $uncertainty');
    if (formula != null) buffer.write(', rumus $formula');
    return buffer.toString();
  }
}

class ReadoutCard extends StatelessWidget {
  const ReadoutCard({
    super.key,
    required this.kind,
    required this.items,
    this.emptyHint,
    this.footer,
  });

  final ReadoutKind kind;
  final List<ReadoutItem> items;
  final String? emptyHint;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final bool calculated = kind == ReadoutKind.calculated;
    final bool observed = kind == ReadoutKind.observed;
    final Color titleColor = calculated || observed ? AppColors.deep : AppColors.textSecondary;

    return Semantics(
      container: true,
      label: 'Bagian ${kind.title}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: calculated ? AppColors.ice : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: calculated
              ? null
              : Border.all(
                  color: observed ? AppColors.primary : AppColors.border,
                  width: observed ? 1.5 : 1,
                ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Row(
                  children: <Widget>[
                    Icon(kind.icon, size: AppSizes.iconSm, color: titleColor),
                    const SizedBox(width: AppSpacing.sm),
                    Text(kind.title, style: AppText.cardTitle.copyWith(color: titleColor)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty && emptyHint != null)
                Text(emptyHint!, style: AppText.body.copyWith(color: AppColors.textSecondary)),
              for (int i = 0; i < items.length; i++) ...<Widget>[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Divider(color: calculated ? AppColors.blue100 : AppColors.border),
                  ),
                _ReadoutRow(item: items[i], strong: calculated),
              ],
              if (footer != null) ...<Widget>[const SizedBox(height: AppSpacing.md), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadoutRow extends StatelessWidget {
  const _ReadoutRow({required this.item, required this.strong});

  final ReadoutItem item;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: item.spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(item.label, style: AppText.caption),
          const SizedBox(height: AppSpacing.xxs),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  if (item.leading != null) ...<Widget>[
                    Icon(item.leading, size: AppSizes.iconSm, color: AppColors.deep),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Text(item.value, style: AppText.measurementValue),
                  if (item.unit != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Text(item.unit!, style: AppText.measurementUnit),
                  ],
                  if (item.uncertainty != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.sm),
                    Text('± ${item.uncertainty}', style: AppText.measurementUnit),
                  ],
                ],
              ),
              if (item.formula != null)
                Text(
                  item.formula!,
                  style: AppText.caption.copyWith(
                    fontFeatures: AppText.tabular,
                    color: strong ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReadoutGroup extends StatelessWidget {
  const ReadoutGroup({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 720 ? 3 : (constraints.maxWidth >= 480 ? 2 : 1);
        if (columns == 1) {
          return Column(
            children: <Widget>[
              for (int i = 0; i < cards.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                SizedBox(width: double.infinity, child: cards[i]),
              ],
            ],
          );
        }
        final double width = (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: <Widget>[for (final Widget card in cards) SizedBox(width: width, child: card)],
        );
      },
    );
  }
}
