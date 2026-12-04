import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/design/app_theme.dart';
import '../../../../shared/widgets/semantic_id.dart';
import '../../domain/question_models.dart';
import '../../state/question_navigator.dart';
import '../option_tile.dart';
import '../question_grid.dart';
import '../question_widgets.dart';

class TeacherQuestionScreen extends StatefulWidget {
  const TeacherQuestionScreen({super.key, required this.bank});

  final QuestionBank bank;

  @override
  State<TeacherQuestionScreen> createState() => _TeacherQuestionScreenState();
}

class _TeacherQuestionScreenState extends State<TeacherQuestionScreen> {
  late final QuestionNavigator _navigator = QuestionNavigator(widget.bank);

  @override
  void dispose() {
    _navigator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _navigator,
      builder: (BuildContext context, Widget? child) {
        final Question question = _navigator.current;
        final int number = _navigator.index + 1;
        return Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            title: Text(widget.bank.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    label: 'Soal $number dari ${_navigator.length}',
                    excludeSemantics: true,
                    child: Text(
                      'Soal $number / ${_navigator.length}',
                      style: AppText.cardTitle.copyWith(
                        color: AppColors.deep,
                        fontFeatures: AppText.tabular,
                      ),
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
                  key: PageStorageKey<String>('guru-${widget.bank.id}'),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: <Widget>[
                    QuestionMetaChips(difficulty: question.difficulty, topic: question.topic),
                    const SizedBox(height: AppSpacing.lg),
                    SemanticId(
                      Sid.teacherQuestion,
                      child: Semantics(
                        container: true,
                        label: 'Soal $number. ${question.text}',
                        excludeSemantics: true,
                        child: Text(question.text, style: AppText.bodyLarge),
                      ),
                    ),
                    if (question.image != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      QuestionImage(asset: question.image!),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    for (int i = 0; i < question.options.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: AppSpacing.md),
                      OptionTile(
                        letter: String.fromCharCode(65 + i),
                        text: question.options[i].text,
                        visual: question.options[i].id == question.correctOptionId
                            ? OptionVisual.answerKey
                            : OptionVisual.idle,
                        onTap: null,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    SemanticId(
                      Sid.teacherCorrectAnswer,
                      child: Semantics(
                        container: true,
                        label:
                            'Jawaban benar: ${String.fromCharCode(65 + question.options.indexWhere((AnswerOption o) => o.id == question.correctOptionId))}. ${question.correctOption.text}',
                        excludeSemantics: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.successTint,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.success, width: 2),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.success,
                                  size: AppSizes.iconLg,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text('Jawaban benar', style: AppText.sectionTitle),
                                      Text(question.correctOption.text, style: AppText.body),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ExplanationCard(text: question.explanation, identifier: Sid.teacherExplanation),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SemanticId(
                            Sid.teacherPrevious,
                            child: FilledButton.tonalIcon(
                              onPressed: _navigator.hasPrevious ? _navigator.previous : null,
                              icon: const Icon(Icons.chevron_left_rounded),
                              label: const Text('Sebelumnya'),
                              style: AppButtons.tonal(),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: SemanticId(
                            Sid.teacherNext,
                            child: FilledButton.tonalIcon(
                              onPressed: _navigator.hasNext ? _navigator.next : null,
                              icon: const Icon(Icons.chevron_right_rounded),
                              iconAlignment: IconAlignment.end,
                              label: const Text('Berikutnya'),
                              style: AppButtons.tonal(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    QuestionGrid(
                      scope: 'teacher',
                      length: _navigator.length,
                      current: _navigator.index,
                      onSelect: _navigator.goTo,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
