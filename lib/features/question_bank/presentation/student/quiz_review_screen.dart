import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/app_services.dart';
import '../../../../core/audio/sfx.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../shared/widgets/semantic_id.dart';
import '../../domain/question_models.dart';
import '../../domain/quiz_models.dart';
import '../option_tile.dart';
import '../question_grid.dart';
import '../question_widgets.dart';

class QuizReviewScreen extends StatefulWidget {
  const QuizReviewScreen({super.key, required this.bank, required this.result});

  final QuestionBank bank;
  final QuizResult result;

  @override
  State<QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<QuizReviewScreen> {
  late int _index = _firstToReview();
  final Set<int> _chimed = <int>{};

  int _firstToReview() {
    final int found = widget.result.items.indexWhere(
      (QuizReviewItem item) => item.outcome != QuizOutcome.correct,
    );
    return found < 0 ? 0 : found;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _chime(_index));
  }

  void _chime(int index) {
    if (!mounted || !_chimed.add(index)) return;
    final QuizOutcome outcome = widget.result.items[index].outcome;
    final SfxController sfx = AppScope.read(context).sfx;
    switch (outcome) {
      case QuizOutcome.correct:
        unawaited(sfx.play(SfxEvent.correct));
      case QuizOutcome.incorrect:
        unawaited(sfx.play(SfxEvent.incorrect));
      case QuizOutcome.unanswered:
        unawaited(sfx.play(SfxEvent.timeout));
    }
  }

  void _go(int target) {
    if (target < 0 || target >= widget.result.items.length || target == _index) return;
    setState(() => _index = target);
    _chime(target);
  }

  CellMark _mark(int index) {
    switch (widget.result.items[index].outcome) {
      case QuizOutcome.correct:
        return CellMark.correct;
      case QuizOutcome.incorrect:
        return CellMark.incorrect;
      case QuizOutcome.unanswered:
        return CellMark.unanswered;
    }
  }

  OptionVisual _visual(QuizReviewItem item, AnswerOption option) {
    final bool isKey = option.id == item.question.correctOptionId;
    final bool chosen = option.id == item.selectedOptionId;
    if (chosen) return isKey ? OptionVisual.correct : OptionVisual.wrong;
    return isKey ? OptionVisual.answerKey : OptionVisual.idle;
  }

  @override
  Widget build(BuildContext context) {
    final List<QuizReviewItem> items = widget.result.items;
    final QuizReviewItem item = items[_index];
    final Question question = item.question;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Tinjau Jawaban'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Center(
              child: Text(
                'Soal ${item.number} / ${items.length}',
                style: AppText.cardTitle.copyWith(
                  color: AppColors.deep,
                  fontFeatures: AppText.tabular,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: PageStorageKey<String>('tinjau-${widget.bank.id}-$_index'),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                QuestionGrid(
                  scope: 'quiz.review',
                  length: items.length,
                  current: _index,
                  markOf: _mark,
                  onSelect: _go,
                ),
                const SizedBox(height: AppSpacing.lg),
                _OutcomeBanner(item: item),
                const SizedBox(height: AppSpacing.lg),
                QuestionMetaChips(difficulty: question.difficulty, topic: question.topic),
                const SizedBox(height: AppSpacing.md),
                SemanticId(
                  Sid.quizReviewItem,
                  child: Semantics(
                    container: true,
                    label: 'Soal ${item.number}. ${question.text}',
                    excludeSemantics: true,
                    child: Text(question.text, style: AppText.bodyLarge),
                  ),
                ),
                if (question.image != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  QuestionImage(asset: question.image!),
                ],
                const SizedBox(height: AppSpacing.lg),
                for (int i = 0; i < question.options.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  OptionTile(
                    letter: String.fromCharCode(65 + i),
                    text: question.options[i].text,
                    visual: _visual(item, question.options[i]),
                    onTap: null,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ExplanationCard(text: question.explanation),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _index > 0 ? () => _go(_index - 1) : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('Sebelumnya'),
                        style: AppButtons.tonal(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _index < items.length - 1 ? () => _go(_index + 1) : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                        iconAlignment: IconAlignment.end,
                        label: const Text('Berikutnya'),
                        style: AppButtons.tonal(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutcomeBanner extends StatelessWidget {
  const _OutcomeBanner({required this.item});

  final QuizReviewItem item;

  @override
  Widget build(BuildContext context) {
    final QuizOutcome outcome = item.outcome;
    final (Color tint, Color color, IconData icon, String title) = switch (outcome) {
      QuizOutcome.correct => (
        AppColors.successTint,
        AppColors.success,
        Icons.check_circle_rounded,
        'Benar',
      ),
      QuizOutcome.incorrect => (
        AppColors.errorTint,
        AppColors.error,
        Icons.cancel_rounded,
        'Salah',
      ),
      QuizOutcome.unanswered => (
        AppColors.warningTint,
        AppColors.warningText,
        Icons.remove_circle_rounded,
        'Tidak dijawab',
      ),
    };
    final String? chosen = item.selectedOption?.text;
    final String detail = switch (outcome) {
      QuizOutcome.correct => 'Jawabanmu: $chosen',
      QuizOutcome.incorrect => 'Jawabanmu: $chosen\nJawaban benar: ${item.correctOption.text}',
      QuizOutcome.unanswered => 'Jawaban benar: ${item.correctOption.text}',
    };
    return Semantics(
      liveRegion: true,
      container: true,
      label: '$title. $detail',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, color: color, size: AppSizes.iconLg),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: AppText.sectionTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(detail, style: AppText.body),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
