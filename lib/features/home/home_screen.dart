import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../app/shell/app_shell.dart';
import '../../core/audio/sfx.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/async_content.dart';
import '../../shared/widgets/brand_logos.dart';
import '../../shared/widgets/organic_background.dart';
import '../../shared/widgets/semantic_id.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/sound_toggle.dart';
import '../materials/domain/material_models.dart';
import '../role/domain/user_role.dart';
import '../virtual_lab/domain/experiment_mode.dart';
import '../virtual_lab/widgets/mode_selector.dart';

class HomeSummary {
  const HomeSummary({this.pptCount, this.lkmCount, this.bankCount, this.role = UserRole.student});

  final int? pptCount;
  final int? lkmCount;
  final int? bankCount;
  final UserRole role;

  String get materialsLine {
    if (pptCount == null && lkmCount == null) return 'PPT & LKM';
    return '${pptCount ?? 0} PPT · ${lkmCount ?? 0} LKM';
  }

  String get questionsLine {
    if (role.isTeacher) {
      return bankCount == null
          ? AppStrings.practiceTeacherLead
          : '$bankCount bank soal · kunci & pembahasan';
    }
    return bankCount == null ? AppStrings.practiceStudentLead : '$bankCount bank soal';
  }
}

Future<HomeSummary> loadHomeSummary(
  AppServices services, {
  UserRole role = UserRole.student,
}) async {
  int? ppt;
  int? lkm;
  int? banks;
  try {
    ppt = (await services.materials.load(MaterialKind.ppt)).entries.length;
  } catch (_) {}
  try {
    lkm = (await services.materials.load(
      MaterialKind.lkm,
    )).entries.where((MaterialEntry entry) => entry.hasVariantFor(role)).length;
  } catch (_) {}
  try {
    banks = (await services.questions.load()).openableCount;
  } catch (_) {}
  return HomeSummary(pptCount: ppt, lkmCount: lkm, bankCount: banks, role: role);
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final UserRole role = services.roleSession.role ?? UserRole.student;
    return Scaffold(
      body: AsyncContent<HomeSummary>(
        key: ValueKey<UserRole>(role),
        load: () => loadHomeSummary(services, role: role),
        skeleton: const Stack(
          children: <Widget>[
            Positioned.fill(child: OrganicBackground()),
            SafeArea(child: HomeSkeleton()),
          ],
        ),
        errorTitle: 'Beranda tidak dapat dimuat',
        builder: (BuildContext context, HomeSummary summary) => OrganicScrollView(
          child: SafeArea(child: _HomeContent(summary: summary)),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.summary});

  final HomeSummary summary;

  Future<void> _confirmSwitch(BuildContext context) async {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.tap));
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text(AppStrings.switchRoleTitle),
        content: const Text(AppStrings.switchRoleBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          SemanticId(
            Sid.confirmSwitchRole,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(AppStrings.switchRole),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) services.roleSession.leave();
  }

  @override
  Widget build(BuildContext context) {
    final ShellActions actions = ShellActions.of(context);
    final bool teacher = summary.role.isTeacher;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const BrandLockup(),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      AppStrings.appName,
                      style: AppText.wordmark.copyWith(fontSize: 22, height: 28 / 22),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SemanticId(Sid.roleBadge, child: _RoleBadge(role: summary.role)),
                  ),
                ),
                const SoundToggle(),
                SemanticId(
                  Sid.switchRole,
                  child: IconButton(
                    tooltip: AppStrings.switchRole,
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.touchMin,
                      minHeight: AppSizes.touchMin,
                    ),
                    onPressed: () => _confirmSwitch(context),
                    icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.deep),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              teacher ? 'Halo, Guru! Siap mendampingi kelas?' : 'Halo! Siap eksplorasi bunyi?',
              style: AppText.pageTitle,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              hero: true,
              identifier: Sid.homeOpenLab,
              padding: const EdgeInsets.all(AppSpacing.xl),
              onTap: () => actions.openLab(),
              semanticLabel: 'Mulai Eksperimen. Jelajahi gelombang bunyi. Buka Virtual Lab.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Mulai Eksperimen', style: AppText.sectionTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Jelajahi gelombang bunyi',
                    style: AppText.body.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ExcludeSemantics(
                    child: FilledButton.icon(
                      onPressed: () => actions.openLab(),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Buka Virtual Lab'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.buttonHeightLarge),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Semantics(header: true, child: const Text('Eksperimen', style: AppText.sectionTitle)),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: AppSizes.touchMin,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final ExperimentMode mode in ExperimentMode.values) ...<Widget>[
                      ModeChip(
                        mode: mode,
                        selected: false,
                        onTap: () => actions.openLab(mode: mode),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool stacked =
                    constraints.maxWidth < 420 && MediaQuery.textScalerOf(context).scale(1) > 1.3;
                final Widget materials = _DestinationCard(
                  identifier: Sid.homeMaterials,
                  icon: Icons.menu_book_rounded,
                  title: AppStrings.navMaterials,
                  description: summary.materialsLine,
                  onTap: () => actions.selectTab(kMaterialsTab),
                );
                final Widget questions = _DestinationCard(
                  identifier: Sid.homePractice,
                  icon: Icons.quiz_rounded,
                  title: AppStrings.navQuestions,
                  description: summary.questionsLine,
                  onTap: () => actions.selectTab(kQuestionsTab),
                );
                if (stacked) {
                  return Column(
                    children: <Widget>[
                      materials,
                      const SizedBox(height: AppSpacing.md),
                      questions,
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: materials),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: questions),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final bool teacher = role.isTeacher;
    final String label = teacher ? AppStrings.roleTeacherBadge : AppStrings.roleStudentBadge;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ice,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.blue100),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                teacher ? Icons.co_present_rounded : Icons.person_rounded,
                size: AppSizes.iconSm,
                color: AppColors.deep,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: AppColors.deep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.identifier,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final String identifier;
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      identifier: identifier,
      onTap: onTap,
      semanticLabel: '$title. $description',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.ice, shape: BoxShape.circle),
            child: SizedBox(
              width: AppSizes.touchMin,
              height: AppSizes.touchMin,
              child: Icon(icon, color: AppColors.deep),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(child: Text(title, style: AppText.cardTitle)),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(description, style: AppText.body.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
