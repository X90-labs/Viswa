import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/app_services.dart';
import '../../../../core/audio/sfx.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/layout/window_class.dart';
import '../../../../shared/widgets/app_route.dart';
import '../../../../shared/widgets/organic_background.dart';
import '../../../../shared/widgets/semantic_id.dart';
import '../../domain/quiz_models.dart';
import '../../state/quiz_session.dart';
import 'quiz_review_screen.dart';
import 'quiz_routes.dart';
import 'quiz_screen.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({super.key, required this.session});

  final QuizSession session;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  bool _announced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_announced) return;
    _announced = true;
    unawaited(AppScope.read(context).sfx.play(SfxEvent.complete));
  }

  String _message(int score) {
    if (score >= 80) return 'Hebat! Kamu sudah menguasai materi ini.';
    if (score >= 60) return 'Bagus! Tinjau soal yang masih keliru agar makin mantap.';
    return 'Ayo berlatih lagi. Tinjau pembahasan untuk memahami konsepnya.';
  }

  void _retry() {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.tap));
    final QuizSession fresh = services.quizSessions.begin(widget.session.bank);
    fresh.start();
    Navigator.of(
      context,
    ).pushReplacement(appRoute<void>((BuildContext context) => QuizScreen(session: fresh)));
  }

  void _review(QuizResult result) {
    unawaited(AppScope.read(context).sfx.play(SfxEvent.tap));
    Navigator.of(context).push(
      appRoute<void>(
        (BuildContext context) => QuizReviewScreen(bank: widget.session.bank, result: result),
        name: QuizRoutes.review,
      ),
    );
  }

  void _finish() {
    AppScope.read(context).quizSessions.end();
    Navigator.of(
      context,
    ).popUntil((Route<dynamic> route) => !QuizRoutes.isQuizRoute(route.settings.name));
  }

  @override
  Widget build(BuildContext context) {
    final QuizResult? result = widget.session.result;
    if (result == null) return const Scaffold(body: SizedBox.shrink());
    final bool wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.medium;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? value) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: const Text('HASIL LATIHAN')),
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
                      Semantics(
                        header: true,
                        child: Text(
                          widget.session.bank.title,
                          style: AppText.sectionTitle,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _ScoreRing(score: result.roundedScore),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _message(result.roundedScore),
                        style: AppText.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _StatGrid(
                        columns: wide ? 4 : 2,
                        children: <Widget>[
                          _Stat(
                            identifier: Sid.quizResultCorrect,
                            label: 'Benar',
                            value: result.correct,
                            icon: Icons.check_circle_rounded,
                            color: AppColors.success,
                            tint: AppColors.successTint,
                          ),
                          _Stat(
                            identifier: Sid.quizResultIncorrect,
                            label: 'Salah',
                            value: result.incorrect,
                            icon: Icons.cancel_rounded,
                            color: AppColors.error,
                            tint: AppColors.errorTint,
                          ),
                          _Stat(
                            identifier: Sid.quizResultUnanswered,
                            label: 'Tidak dijawab',
                            value: result.unanswered,
                            icon: Icons.remove_circle_rounded,
                            color: AppColors.warningText,
                            tint: AppColors.warningTint,
                          ),
                          _Stat(
                            identifier: Sid.quizResultTotal,
                            label: 'Total soal',
                            value: result.total,
                            icon: Icons.format_list_numbered_rounded,
                            color: AppColors.deep,
                            tint: AppColors.ice,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SemanticId(
                        Sid.quizReview,
                        child: FilledButton.icon(
                          onPressed: () => _review(result),
                          icon: const Icon(Icons.fact_check_rounded),
                          label: const Text('Tinjau Jawaban'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SemanticId(
                        Sid.quizRetry,
                        child: OutlinedButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Ulangi Latihan'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(onPressed: _finish, child: const Text('Selesai')),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final bool reduced = context.reducedMotion;
    return SemanticId(
      Sid.quizResultScore,
      child: Semantics(
        container: true,
        liveRegion: true,
        label: 'Nilai: $score',
        excludeSemantics: true,
        child: Center(
          child: SizedBox(
            width: 168,
            height: 168,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: score / 100),
              duration: AppMotion.resolve(
                const Duration(milliseconds: 900),
                reducedMotion: reduced,
              ),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) => Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 168,
                    height: 168,
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 12,
                      strokeCap: StrokeCap.round,
                      backgroundColor: AppColors.border,
                      color: AppColors.primary,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Nilai', style: AppText.caption),
                      Text(
                        '$score',
                        style: AppText.display.copyWith(
                          fontSize: 52,
                          height: 1.1,
                          fontFeatures: AppText.tabular,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < children.length; start += columns) {
      final List<Widget> slice = children.sublist(
        start,
        start + columns > children.length ? children.length : start + columns,
      );
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < columns; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: i < slice.length ? slice[i] : const SizedBox.shrink()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.identifier,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String identifier;
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      identifier: identifier,
      label: '$label: $value',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, color: color, size: AppSizes.iconMd),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$value',
                style: AppText.pageTitle.copyWith(color: color, fontFeatures: AppText.tabular),
              ),
              Text(
                label,
                style: AppText.caption.copyWith(color: AppColors.textPrimary),
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
