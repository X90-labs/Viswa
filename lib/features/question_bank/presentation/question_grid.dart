import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/focus_ring.dart';
import '../../../shared/widgets/semantic_id.dart';

enum CellMark { none, correct, incorrect, unanswered }

class QuestionGrid extends StatelessWidget {
  const QuestionGrid({
    super.key,
    required this.length,
    required this.current,
    required this.onSelect,
    required this.scope,
    this.markOf,
  });

  final int length;
  final int current;
  final ValueChanged<int> onSelect;
  final String scope;
  final CellMark Function(int index)? markOf;

  static String statusOf(CellMark mark) {
    switch (mark) {
      case CellMark.none:
        return '';
      case CellMark.correct:
        return ', benar';
      case CellMark.incorrect:
        return ', salah';
      case CellMark.unanswered:
        return ', tidak dijawab';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Navigator nomor soal',
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: <Widget>[
          for (int i = 0; i < length; i++)
            SemanticId(
              Sid.gridCell(scope, i + 1),
              child: _Cell(
                number: i + 1,
                mark: markOf?.call(i) ?? CellMark.none,
                current: i == current,
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.number,
    required this.mark,
    required this.current,
    required this.onTap,
  });

  final int number;
  final CellMark mark;
  final bool current;
  final VoidCallback onTap;

  Color get _fill {
    switch (mark) {
      case CellMark.correct:
        return AppColors.successTint;
      case CellMark.incorrect:
        return AppColors.errorTint;
      case CellMark.unanswered:
        return AppColors.warningTint;
      case CellMark.none:
        return current ? AppColors.ice : AppColors.white;
    }
  }

  Widget? get _badge {
    switch (mark) {
      case CellMark.correct:
        return const Icon(Icons.check_rounded, size: 12, color: AppColors.success);
      case CellMark.incorrect:
        return const Icon(Icons.close_rounded, size: 12, color: AppColors.error);
      case CellMark.unanswered:
        return const Icon(Icons.remove_rounded, size: 12, color: AppColors.warningText);
      case CellMark.none:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget? badge = _badge;
    return Semantics(
      button: true,
      selected: current,
      label: 'Soal $number${QuestionGrid.statusOf(mark)}${current ? ', sedang dibuka' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: AppSizes.touchMin,
        height: AppSizes.touchMin,
        child: Center(
          child: FocusRing(
            radius: AppRadius.sm,
            child: Material(
              color: _fill,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                side: BorderSide(
                  color: current ? AppColors.deep : AppColors.borderStrong,
                  width: current ? 2.5 : 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: onTap,
                child: SizedBox(
                  width: AppSizes.questionGridCell,
                  height: AppSizes.questionGridCell,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Text(
                        '$number',
                        style: AppText.button.copyWith(
                          color: AppColors.deep,
                          fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                      if (badge != null) Positioned(right: 3, top: 3, child: badge),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
