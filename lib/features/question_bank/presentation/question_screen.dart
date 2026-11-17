import 'package:flutter/material.dart';

import '../../../app/app_services.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/design/app_theme.dart';
import '../../../shared/widgets/app_banner.dart';
import '../domain/question_models.dart';
import '../state/question_session.dart';
import 'option_tile.dart';
import 'question_grid.dart';

class QuestionScreen extends StatelessWidget {
  const QuestionScreen({super.key, required this.bank});

  final QuestionBank bank;

  @override
  Widget build(BuildContext context) {
    final QuestionSession session = AppScope.of(context).sessions.of(bank);
    return ListenableBuilder(
      listenable: session,
      builder: (BuildContext context, Widget? child) {
        final Question question = session.current;
        final bool checked = session.isChecked(question);
        return Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            title: Text(bank.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    label: 'Soal ${session.index + 1} dari ${session.length}',
                    excludeSemantics: true,
                    child: Text(
                      'Soal ${session.index + 1} / ${session.length}',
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
                  key: PageStorageKey<String>('soal-${bank.id}'),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: <Widget>[
                    _Meta(question: question),
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      container: true,
                      label: 'Soal ${session.index + 1}. ${question.text}',
                      excludeSemantics: true,
                      child: Text(question.text, style: AppText.bodyLarge),
                    ),
                    if (question.image != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      _QuestionImage(asset: question.image!),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    for (int i = 0; i < question.options.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: AppSpacing.md),
                      OptionTile(
                        letter: String.fromCharCode(65 + i),
                        text: question.options[i].text,
                        visual: _visualFor(session, question, question.options[i]),
                        onTap: checked ? null : () => session.select(question.options[i].id),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    if (!checked)
                      FilledButton.icon(
                        onPressed: session.canCheck ? session.check : null,
                        icon: const Icon(Icons.fact_check_rounded),
                        label: const Text('Periksa Jawaban'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
                        ),
                      )
                    else ...<Widget>[
                      _Feedback(session: session, question: question),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: session.retry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: session.hasPrevious ? session.previous : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                            label: const Text('Sebelumnya'),
                            style: AppButtons.tonal(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: session.hasNext ? session.next : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                            iconAlignment: IconAlignment.end,
                            label: const Text('Berikutnya'),
                            style: AppButtons.tonal(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    QuestionGrid(session: session),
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

  OptionVisual _visualFor(QuestionSession session, Question question, AnswerOption option) {
    final String? selected = session.selectedFor(question);
    if (!session.isChecked(question)) {
      return selected == option.id ? OptionVisual.selected : OptionVisual.idle;
    }
    final bool isKey = option.id == question.correctOptionId;
    if (selected == option.id) return isKey ? OptionVisual.correct : OptionVisual.wrong;
    return isKey ? OptionVisual.answerKey : OptionVisual.idle;
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.question});

  final Question question;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, {Color? background, Color? foreground}) => DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? AppColors.ice,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: Text(
          label,
          style: AppText.caption.copyWith(
            color: foreground ?? AppColors.deep,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[chip(question.difficulty.label), chip('Topik: ${question.topic}')],
    );
  }
}

class _QuestionImage extends StatelessWidget {
  const _QuestionImage({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        semanticLabel: 'Gambar pendukung soal',
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          debugPrint('Gambar soal tidak dapat dimuat ($asset): $error');
          return const AppBanner(
            kind: BannerKind.warning,
            message: 'Gambar soal tidak dapat dimuat. Soal tetap dapat dijawab.',
          );
        },
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.session, required this.question});

  final QuestionSession session;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final bool correct = session.isCorrect(question) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          container: true,
          label: correct ? 'Benar' : 'Kurang tepat',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: correct ? AppColors.successTint : AppColors.errorTint,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: correct ? AppColors.success : AppColors.error, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: <Widget>[
                  Icon(
                    correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: correct ? AppColors.success : AppColors.error,
                    size: AppSizes.iconLg,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(correct ? 'Benar' : 'Kurang tepat', style: AppText.sectionTitle),
                        if (!correct)
                          Text(
                            'Jawaban benar: ${question.correctOption.text}',
                            style: AppText.body,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.ice,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.info_rounded, color: AppColors.deep, size: AppSizes.iconMd),
                    const SizedBox(width: AppSpacing.sm),
                    Semantics(
                      header: true,
                      child: const Text('Penjelasan', style: AppText.cardTitle),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(question.explanation, style: AppText.body),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
