import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/app_services.dart';
import '../../../../core/audio/sfx.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/strings.dart';
import '../../../../shared/widgets/app_route.dart';
import '../../../../shared/widgets/organic_background.dart';
import '../../../../shared/widgets/semantic_id.dart';
import '../../../../shared/widgets/sound_toggle.dart';
import '../../domain/question_models.dart';
import '../../state/quiz_session.dart';
import 'quiz_routes.dart';
import 'quiz_screen.dart';

class QuizIntroScreen extends StatelessWidget {
  const QuizIntroScreen({super.key, required this.bank});

  final QuestionBank bank;

  void _start(BuildContext context) {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.tap));
    final QuizSession session = services.quizSessions.begin(bank);
    session.start();
    Navigator.of(context, rootNavigator: true).push(
      appRoute<void>((BuildContext context) => QuizScreen(session: session), name: QuizRoutes.quiz),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final int seconds = services.quizConfig.seconds;
    final int count = bank.questions.length;
    return Scaffold(
      bottomNavigationBar: Material(
        color: AppColors.white,
        elevation: 6,
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SemanticId(
                  Sid.quizStart,
                  child: FilledButton.icon(
                    onPressed: () => _start(context),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Mulai Latihan'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text(AppStrings.practiceTitle),
        actions: const <Widget>[
          SoundToggle(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.light)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: <Widget>[
                    Semantics(header: true, child: Text(bank.title, style: AppText.pageTitle)),
                    if (bank.description.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        bank.description,
                        style: AppText.body.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    _InfoRow(
                      icon: Icons.format_list_numbered_rounded,
                      label: 'Jumlah soal',
                      value: '$count soal',
                      identifier: 'quiz.intro.count',
                    ),
                    _InfoRow(
                      icon: Icons.timer_rounded,
                      label: 'Waktu per soal',
                      value: '$seconds detik',
                      identifier: 'quiz.intro.duration',
                    ),
                    const _InfoRow(
                      icon: Icons.calculate_rounded,
                      label: 'Penilaian',
                      value:
                          'Nilai = jawaban benar ÷ jumlah soal × 100. Soal tak dijawab dihitung salah.',
                      identifier: 'quiz.intro.scoring',
                    ),
                    const _InfoRow(
                      icon: Icons.visibility_off_rounded,
                      label: 'Pembahasan',
                      value: 'Benar atau salah baru ditampilkan setelah semua soal selesai.',
                      identifier: 'quiz.intro.deferred',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SoundSwitchTile(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.identifier,
  });

  final IconData icon;
  final String label;
  final String value;
  final String identifier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        container: true,
        identifier: identifier,
        label: '$label: $value',
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DecoratedBox(
                  decoration: const BoxDecoration(color: AppColors.ice, shape: BoxShape.circle),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(icon, color: AppColors.deep, size: AppSizes.iconMd),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(label, style: AppText.caption),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(value, style: AppText.cardTitle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
