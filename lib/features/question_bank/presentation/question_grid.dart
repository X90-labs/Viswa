import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/focus_ring.dart';
import '../state/question_session.dart';

class QuestionGrid extends StatelessWidget {
  const QuestionGrid({super.key, required this.session});

  final QuestionSession session;

  String _status(AnswerProgress progress) {
    switch (progress) {
      case AnswerProgress.unanswered:
        return 'belum dijawab';
      case AnswerProgress.selected:
        return 'sudah dipilih';
      case AnswerProgress.checked:
        return 'sudah diperiksa';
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
          for (int i = 0; i < session.length; i++)
            _Cell(
              number: i + 1,
              progress: session.progressOf(session.bank.questions[i]),
              current: i == session.index,
              status: _status(session.progressOf(session.bank.questions[i])),
              onTap: () => session.goTo(i),
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.number,
    required this.progress,
    required this.current,
    required this.status,
    required this.onTap,
  });

  final int number;
  final AnswerProgress progress;
  final bool current;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool filled = progress != AnswerProgress.unanswered;
    return Semantics(
      button: true,
      selected: current,
      label: 'Soal $number, $status${current ? ', sedang dibuka' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: AppSizes.touchMin,
        height: AppSizes.touchMin,
        child: Center(
          child: FocusRing(
            radius: AppRadius.sm,
            child: Material(
              color: filled ? AppColors.ice : AppColors.white,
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
                      if (progress == AnswerProgress.selected)
                        const Positioned(
                          right: 4,
                          top: 4,
                          child: Icon(Icons.circle, size: 7, color: AppColors.primary),
                        ),
                      if (progress == AnswerProgress.checked)
                        const Positioned(
                          right: 3,
                          top: 3,
                          child: Icon(Icons.check_rounded, size: 12, color: AppColors.deep),
                        ),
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
