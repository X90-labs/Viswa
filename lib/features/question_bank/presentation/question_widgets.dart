import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/app_banner.dart';
import '../domain/question_models.dart';

class QuestionMetaChips extends StatelessWidget {
  const QuestionMetaChips({super.key, required this.difficulty, required this.topic});

  final Difficulty difficulty;
  final String topic;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label) => DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: Text(
          label,
          style: AppText.caption.copyWith(color: AppColors.deep, fontWeight: FontWeight.w700),
        ),
      ),
    );
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[chip(difficulty.label), chip('Topik: $topic')],
    );
  }
}

class QuestionImage extends StatelessWidget {
  const QuestionImage({super.key, required this.asset});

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

class ExplanationCard extends StatelessWidget {
  const ExplanationCard({super.key, required this.text, this.identifier});

  final String text;
  final String? identifier;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      identifier: identifier,
      child: DecoratedBox(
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
              Text(text, style: AppText.body),
            ],
          ),
        ),
      ),
    );
  }
}
