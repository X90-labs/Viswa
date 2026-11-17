import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../app/shell/app_shell.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/async_content.dart';
import '../../shared/widgets/brand_logos.dart';
import '../../shared/widgets/organic_background.dart';
import '../../shared/widgets/skeleton.dart';
import '../materials/domain/material_models.dart';
import '../virtual_lab/domain/experiment_mode.dart';
import '../virtual_lab/widgets/mode_selector.dart';

class HomeSummary {
  const HomeSummary({this.pptCount, this.lkpdCount, this.bankCount});

  final int? pptCount;
  final int? lkpdCount;
  final int? bankCount;

  String get materialsLine {
    if (pptCount == null && lkpdCount == null) return 'PPT & LKPD';
    return '${pptCount ?? 0} PPT · ${lkpdCount ?? 0} LKPD';
  }

  String get questionsLine => bankCount == null ? 'Latihan soal' : '$bankCount bank soal';
}

Future<HomeSummary> loadHomeSummary(AppServices services) async {
  int? ppt;
  int? lkpd;
  int? banks;
  try {
    ppt = (await services.materials.load(MaterialKind.ppt)).items.length;
  } catch (_) {}
  try {
    lkpd = (await services.materials.load(MaterialKind.lkpd)).items.length;
  } catch (_) {}
  try {
    banks = (await services.questions.load()).openableCount;
  } catch (_) {}
  return HomeSummary(pptCount: ppt, lkpdCount: lkpd, bankCount: banks);
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    return Scaffold(
      body: AsyncContent<HomeSummary>(
        load: () => loadHomeSummary(services),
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

  @override
  Widget build(BuildContext context) {
    final ShellActions actions = ShellActions.of(context);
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
            const SizedBox(height: AppSpacing.xxl),
            const Text('Halo! Siap eksplorasi bunyi?', style: AppText.pageTitle),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              hero: true,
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
                  icon: Icons.menu_book_rounded,
                  title: AppStrings.navMaterials,
                  description: summary.materialsLine,
                  onTap: () => actions.selectTab(kMaterialsTab),
                );
                final Widget questions = _DestinationCard(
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

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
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
