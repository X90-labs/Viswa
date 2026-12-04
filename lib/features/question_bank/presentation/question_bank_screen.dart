import 'package:flutter/material.dart';

import '../../../app/app_services.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_route.dart';
import '../../../shared/widgets/async_content.dart';
import '../../../shared/widgets/organic_background.dart';
import '../../../shared/widgets/semantic_id.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/sound_toggle.dart';
import '../../../shared/widgets/state_views.dart';
import '../../role/domain/user_role.dart';
import '../data/question_repository.dart';
import '../domain/question_models.dart';
import 'student/quiz_intro_screen.dart';
import 'teacher/teacher_question_screen.dart';

class QuestionBankScreen extends StatelessWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final UserRole role = services.roleSession.role ?? UserRole.student;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(AppStrings.navQuestions),
        actions: const <Widget>[
          SoundToggle(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.light)),
          AsyncContent<QuestionCatalog>(
            key: ValueKey<UserRole>(role),
            load: () => services.questions.load(refresh: true),
            skeleton: const CardListSkeleton(count: 4, cardHeight: 132),
            errorTitle: 'Soal latihan tidak dapat dimuat',
            errorMessage: AppStrings.assetError,
            builder: (BuildContext context, QuestionCatalog catalog) {
              if (catalog.entries.isEmpty) {
                return const EmptyState(
                  icon: Icons.quiz_outlined,
                  title: 'Belum ada soal latihan',
                  message: 'Belum ada bank soal yang dipasang pada aplikasi ini.',
                );
              }
              final int columns = switch (context.windowClass) {
                WindowClass.compact => 1,
                WindowClass.medium => 2,
                WindowClass.expanded => 2,
              };
              return Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      0,
                    ),
                    child: _RoleNote(role: role, seconds: services.quizConfig.seconds),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisSpacing: AppSpacing.md,
                        mainAxisExtent:
                            190 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.4),
                      ),
                      itemCount: catalog.entries.length,
                      itemBuilder: (BuildContext context, int index) {
                        final BankEntryResult result = catalog.entries[index];
                        return result.isOpenable
                            ? _BankCard(bank: result.bank!, role: role)
                            : _BrokenBankCard(result: result);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RoleNote extends StatelessWidget {
  const _RoleNote({required this.role, required this.seconds});

  final UserRole role;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final String text = role.isTeacher
        ? 'Mode guru: kunci jawaban dan pembahasan langsung ditampilkan. Tidak ada skor murid.'
        : 'Setiap soal punya waktu $seconds detik. Jawaban dan pembahasan dibuka setelah semua soal selesai.';
    return Semantics(
      container: true,
      label: text,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ice,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                role.isTeacher ? Icons.co_present_rounded : Icons.timer_rounded,
                size: AppSizes.iconMd,
                color: AppColors.deep,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(text, style: AppText.body)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.bank, required this.role});

  final QuestionBank bank;
  final UserRole role;

  void _open(BuildContext context) {
    final Widget screen = role.isTeacher
        ? TeacherQuestionScreen(bank: bank)
        : QuizIntroScreen(bank: bank);
    Navigator.of(context).push(appRoute<void>((BuildContext context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final List<String> topics = bank.topics;
    return AppCard(
      identifier: Sid.bank(bank.id),
      onTap: () => _open(context),
      semanticLabel:
          '${bank.title}. ${bank.questions.length} soal. ${bank.description}${topics.isEmpty ? '' : '. Topik ${topics.join(', ')}'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const DecoratedBox(
                decoration: BoxDecoration(color: AppColors.ice, shape: BoxShape.circle),
                child: SizedBox(
                  width: AppSizes.touchMin,
                  height: AppSizes.touchMin,
                  child: Icon(Icons.quiz_rounded, color: AppColors.deep),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  bank.title,
                  style: AppText.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: Text(
              bank.description,
              style: AppText.body.copyWith(color: AppColors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _Tag('${bank.questions.length} soal', icon: Icons.format_list_numbered_rounded),
              if (topics.isNotEmpty) _Tag(topics.first),
              if (topics.length > 1) _Tag('+${topics.length - 1} topik'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 14, color: AppColors.deep),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: AppColors.deep, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrokenBankCard extends StatefulWidget {
  const _BrokenBankCard({required this.result});

  final BankEntryResult result;

  @override
  State<_BrokenBankCard> createState() => _BrokenBankCardState();
}

class _BrokenBankCardState extends State<_BrokenBankCard> {
  bool _showDetail = false;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.errorTint,
      semanticLabel: 'Bank soal ${widget.result.entry.id}. Tidak dapat dibuka.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.error_rounded, color: AppColors.error, size: AppSizes.iconLg),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  widget.result.entry.id,
                  style: AppText.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text('Tidak dapat dibuka', style: AppText.cardTitle),
          const SizedBox(height: AppSpacing.xxs),
          Expanded(
            child: _showDetail
                ? SingleChildScrollView(
                    child: SelectableText(
                      widget.result.detail,
                      style: AppText.caption.copyWith(color: AppColors.textPrimary),
                    ),
                  )
                : const Text(
                    'Datanya tidak valid. Bank soal lain tetap dapat dipakai.',
                    style: AppText.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _showDetail = !_showDetail),
              child: Text(_showDetail ? AppStrings.hideDetail : AppStrings.showDetail),
            ),
          ),
        ],
      ),
    );
  }
}
