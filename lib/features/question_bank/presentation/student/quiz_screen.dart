import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/app_services.dart';
import '../../../../core/audio/sfx.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/layout/window_class.dart';
import '../../../../core/strings.dart';
import '../../../../shared/widgets/app_route.dart';
import '../../../../shared/widgets/semantic_id.dart';
import '../../../../shared/widgets/sound_toggle.dart';
import '../../domain/question_models.dart';
import '../../domain/quiz_models.dart';
import '../../state/quiz_session.dart';
import '../option_tile.dart';
import '../question_widgets.dart';
import 'quiz_result_screen.dart';
import 'quiz_routes.dart';

String formatClock(int seconds) {
  final int clamped = seconds < 0 ? 0 : seconds;
  final String minutes = (clamped ~/ 60).toString().padLeft(2, '0');
  final String rest = (clamped % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.session});

  final QuizSession session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  StreamSubscription<QuizEvent>? _events;
  String _announcement = '';

  QuizSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _events = _session.events.listen(_onEvent);
    _session.remainingSeconds.addListener(_onSeconds);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.remainingSeconds.removeListener(_onSeconds);
    unawaited(_events?.cancel());
    _session.pause();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _session.resume();
    } else {
      _session.pause();
    }
  }

  void _onSeconds() {
    final int left = _session.remainingSeconds.value;
    final int total = _session.config.seconds;
    if (_session.phase != QuizPhase.answering) return;
    if (left == 10 && total > 10 || left == 5 && total > 5) {
      setState(() => _announcement = 'Sisa waktu $left detik');
    }
  }

  void _onEvent(QuizEvent event) {
    if (!mounted) return;
    final AppServices services = AppScope.read(context);
    switch (event) {
      case QuizEvent.timedOut:
        unawaited(services.sfx.play(SfxEvent.timeout));
        setState(() => _announcement = 'Waktu habis. Soal dihitung tidak dijawab.');
      case QuizEvent.advanced:
        setState(() => _announcement = '');
      case QuizEvent.completed:
        Navigator.of(context).pushReplacement(
          appRoute<void>(
            (BuildContext context) => QuizResultScreen(session: _session),
            name: QuizRoutes.result,
          ),
        );
      case QuizEvent.started:
      case QuizEvent.submitted:
        break;
    }
  }

  Future<void> _confirmExit() async {
    final AppServices services = AppScope.read(context);
    _session.pause();
    final bool? leave = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Keluar dari latihan?'),
        content: const Text('Jawabanmu pada latihan ini tidak akan disimpan.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Lanjutkan'),
          ),
          SemanticId(
            Sid.quizExit,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Keluar'),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (leave == true) {
      services.quizSessions.end();
      Navigator.of(context).pop();
    } else {
      _session.resume();
    }
  }

  void _submit() {
    final AppServices services = AppScope.read(context);
    if (_session.submit()) unawaited(services.sfx.play(SfxEvent.tap));
  }

  void _next() {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.tap));
    _session.next();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _confirmExit();
      },
      child: ListenableBuilder(
        listenable: _session,
        builder: (BuildContext context, Widget? child) {
          final QuizQuestionView? view = _session.currentView;
          if (view == null) return const Scaffold(body: SizedBox.shrink());
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Keluar dari latihan',
                onPressed: _confirmExit,
                icon: const Icon(Icons.close_rounded),
              ),
              title: const Text(
                AppStrings.practiceTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: const <Widget>[
                SoundToggle(),
                SizedBox(width: AppSpacing.xs),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final bool tight =
                          constraints.maxHeight < 560 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.5;
                      final Widget footer = _Footer(
                        session: _session,
                        onSubmit: _submit,
                        onNext: _next,
                      );
                      return Column(
                        children: <Widget>[
                          _Header(session: _session, view: view),
                          Expanded(
                            child: _Body(
                              session: _session,
                              view: view,
                              trailing: tight ? footer : null,
                            ),
                          ),
                          if (!tight) footer,
                          Semantics(
                            liveRegion: true,
                            label: _announcement,
                            excludeSemantics: true,
                            child: const SizedBox(width: 0, height: 0),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.session, required this.view});

  final QuizSession session;
  final QuizQuestionView view;

  @override
  Widget build(BuildContext context) {
    final bool reduced = context.reducedMotion;
    final String number = view.number.toString().padLeft(2, '0');
    final String total = view.total.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(),
                child: SemanticId(
                  Sid.quizProgress,
                  child: Semantics(
                    liveRegion: true,
                    label: 'Soal ${view.number} dari ${view.total}',
                    excludeSemantics: true,
                    child: Text(
                      'SOAL $number / $total',
                      style: AppText.sectionTitle.copyWith(
                        color: AppColors.deep,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: session.remainingSeconds,
                builder: (BuildContext context, int seconds, Widget? child) {
                  final bool urgent = seconds <= 5 && session.phase == QuizPhase.answering;
                  return SemanticId(
                    Sid.quizTimer,
                    child: Semantics(
                      label: 'Sisa waktu ${formatClock(seconds)}',
                      value: '$seconds',
                      excludeSemantics: true,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: urgent ? AppColors.errorTint : AppColors.ice,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: urgent ? AppColors.error : AppColors.blue100),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.timer_rounded,
                                  size: AppSizes.iconSm,
                                  color: urgent ? AppColors.error : AppColors.deep,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'Sisa waktu: ${formatClock(seconds)}',
                                  style: AppText.cardTitle.copyWith(
                                    color: urgent ? AppColors.error : AppColors.deep,
                                    fontFeatures: AppText.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: (view.number - 1) / view.total),
              duration: AppMotion.resolve(AppMotion.slow, reducedMotion: reduced),
              builder: (BuildContext context, double value, Widget? child) =>
                  LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    semanticsLabel: 'Kemajuan latihan',
                  ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueListenableBuilder<int>(
            valueListenable: session.remainingSeconds,
            builder: (BuildContext context, int seconds, Widget? child) {
              final double fraction = (seconds / session.config.seconds).clamp(0.0, 1.0);
              final bool urgent = seconds <= 5 && session.phase == QuizPhase.answering;
              return ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: fraction),
                    duration: AppMotion.resolve(
                      const Duration(milliseconds: 900),
                      reducedMotion: reduced,
                    ),
                    curve: Curves.linear,
                    builder: (BuildContext context, double value, Widget? child) =>
                        LinearProgressIndicator(
                          value: value,
                          minHeight: 8,
                          backgroundColor: AppColors.border,
                          color: urgent ? AppColors.error : AppColors.primary,
                        ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.session, required this.view, this.trailing});

  final QuizSession session;
  final QuizQuestionView view;
  final Widget? trailing;

  OptionVisual _visual(AnswerOption option) =>
      session.selectedOptionId == option.id ||
          session.phase == QuizPhase.submitted && session.selectedOptionId == option.id
      ? OptionVisual.selected
      : OptionVisual.idle;

  @override
  Widget build(BuildContext context) {
    final bool locked = session.phase != QuizPhase.answering;
    return ListView(
      key: PageStorageKey<String>('kuis-${view.id}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        QuestionMetaChips(difficulty: view.difficulty, topic: view.topic),
        const SizedBox(height: AppSpacing.lg),
        SemanticId(
          Sid.quizQuestion,
          child: Semantics(
            container: true,
            label: 'Soal ${view.number}. ${view.text}',
            excludeSemantics: true,
            child: Text(view.text, style: AppText.bodyLarge),
          ),
        ),
        if (view.image != null) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          QuestionImage(asset: view.image!),
        ],
        const SizedBox(height: AppSpacing.xl),
        for (int i = 0; i < view.options.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          OptionTile(
            identifier: Sid.option(view.options[i].id),
            letter: String.fromCharCode(65 + i),
            text: view.options[i].text,
            visual: _visual(view.options[i]),
            onTap: locked ? null : () => session.select(view.options[i].id),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ?trailing,
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.session, required this.onSubmit, required this.onNext});

  final QuizSession session;
  final VoidCallback onSubmit;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final QuizPhase phase = session.phase;
    final Widget content;
    if (phase == QuizPhase.answering) {
      content = SemanticId(
        Sid.quizSubmit,
        child: FilledButton.icon(
          onPressed: session.canSubmit ? onSubmit : null,
          icon: const Icon(Icons.send_rounded),
          label: const Text('Kirim Jawaban'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
          ),
        ),
      );
    } else if (phase == QuizPhase.submitted) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _Notice(
            identifier: Sid.quizConfirmation,
            icon: Icons.lock_rounded,
            message:
                'Jawabanmu sudah tersimpan dan terkunci. Hasil dibuka setelah semua soal selesai.',
            background: AppColors.ice,
            foreground: AppColors.deep,
          ),
          const SizedBox(height: AppSpacing.md),
          SemanticId(
            session.isLast ? Sid.quizFinish : Sid.quizNext,
            child: FilledButton.icon(
              onPressed: onNext,
              icon: Icon(session.isLast ? Icons.flag_rounded : Icons.arrow_forward_rounded),
              iconAlignment: IconAlignment.end,
              label: Text(session.isLast ? 'Selesai' : 'Soal Berikutnya'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
              ),
            ),
          ),
        ],
      );
    } else {
      content = _Notice(
        identifier: Sid.quizTimeout,
        icon: Icons.hourglass_bottom_rounded,
        message: session.isLast
            ? 'Waktu habis. Soal ini dihitung tidak dijawab. Menyiapkan hasil…'
            : 'Waktu habis. Soal ini dihitung tidak dijawab. Pindah ke soal berikutnya…',
        background: AppColors.warningTint,
        foreground: AppColors.warningText,
      );
    }
    return Material(
      color: AppColors.white,
      elevation: 6,
      child: Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: content),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.identifier,
    required this.icon,
    required this.message,
    required this.background,
    required this.foreground,
  });

  final String identifier;
  final IconData icon;
  final String message;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return SemanticId(
      identifier,
      child: Semantics(
        liveRegion: true,
        container: true,
        label: message,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                Icon(icon, color: foreground, size: AppSizes.iconMd),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(message, style: AppText.body.copyWith(color: foreground)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
