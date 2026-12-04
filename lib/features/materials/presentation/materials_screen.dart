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
import '../../../shared/widgets/state_views.dart';
import '../../role/domain/user_role.dart';
import '../domain/material_models.dart';
import 'material_detail_screen.dart';
import 'page_reader.dart';

class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: MaterialKind.values.length,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text(AppStrings.navMaterials),
          bottom: TabBar(
            tabs: <Widget>[
              for (final MaterialKind kind in MaterialKind.values)
                SemanticId(
                  kind == MaterialKind.ppt ? Sid.materialsTabPpt : Sid.materialsTabLkm,
                  child: Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          kind == MaterialKind.ppt
                              ? Icons.slideshow_rounded
                              : Icons.assignment_rounded,
                          size: AppSizes.iconSm,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(kind.label),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        body: Stack(
          children: <Widget>[
            const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.light)),
            TabBarView(
              children: <Widget>[
                for (final MaterialKind kind in MaterialKind.values) MaterialList(kind: kind),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MaterialList extends StatelessWidget {
  const MaterialList({super.key, required this.kind});

  final MaterialKind kind;

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppScope.of(context);
    final UserRole role = services.roleSession.role ?? UserRole.student;
    return AsyncContent<MaterialManifest>(
      key: ValueKey<String>('${kind.wire}-${role.wire}'),
      load: () => services.materials.load(kind, refresh: true),
      skeleton: const CardListSkeleton(count: 3, cardHeight: 220),
      errorTitle: 'Daftar materi tidak dapat dimuat',
      errorMessage: AppStrings.assetError,
      builder: (BuildContext context, MaterialManifest manifest) {
        if (manifest.entries.isEmpty) {
          return _wrap(
            kind,
            role,
            EmptyState(
              icon: kind == MaterialKind.ppt ? Icons.slideshow_outlined : Icons.assignment_outlined,
              title: 'Materi belum tersedia',
              message: kind == MaterialKind.ppt
                  ? 'Belum ada materi PPT yang dipasang pada aplikasi ini.'
                  : 'Belum ada LKM yang dipasang pada aplikasi ini.',
            ),
          );
        }
        final int columns = switch (context.windowClass) {
          WindowClass.compact => 1,
          WindowClass.medium => 2,
          WindowClass.expanded => 3,
        };
        return _wrap(
          kind,
          role,
          GridView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              mainAxisExtent: kind == MaterialKind.ppt ? 292 : 360,
            ),
            itemCount: manifest.entries.length,
            itemBuilder: (BuildContext context, int index) =>
                MaterialCard(entry: manifest.entries[index], kind: kind, role: role),
          ),
        );
      },
    );
  }

  Widget _wrap(MaterialKind kind, UserRole role, Widget body) {
    if (!kind.isRoleSpecific) return body;
    return SemanticId(
      role.isTeacher ? Sid.materialsLkmTeacher : Sid.materialsLkmStudent,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _VariantChip(role: role),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _VariantChip extends StatelessWidget {
  const _VariantChip({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final String label = role.isTeacher ? AppStrings.lkmTeacherOnly : AppStrings.lkmStudentOnly;
    return Semantics(
      label: 'LKM $label',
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
                role.isTeacher ? Icons.co_present_rounded : Icons.person_rounded,
                size: AppSizes.iconSm,
                color: AppColors.deep,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'LKM · $label',
                style: AppText.caption.copyWith(color: AppColors.deep, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MaterialCard extends StatelessWidget {
  const MaterialCard({super.key, required this.entry, required this.kind, required this.role});

  final MaterialEntry entry;
  final MaterialKind kind;
  final UserRole role;

  void _open(BuildContext context, MaterialItem item) {
    final Widget screen = kind == MaterialKind.ppt
        ? MaterialDetailScreen(item: item)
        : PageReaderScreen(item: item, kind: kind, audience: role);
    Navigator.of(context).push(appRoute<void>((BuildContext context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final MaterialItem? item = entry.variantFor(role);
    if (item == null) return _MissingVariantCard(entry: entry, role: role);
    final String identifier = kind == MaterialKind.lkm
        ? Sid.lkmCard('${role.wire}.${entry.id}')
        : 'materials.ppt.${entry.id}';
    return AppCard(
      identifier: identifier,
      padding: EdgeInsets.zero,
      onTap: () => _open(context, item),
      semanticLabel:
          '${item.title}${kind == MaterialKind.lkm ? ', ${role.isTeacher ? AppStrings.lkmTeacherOnly : AppStrings.lkmStudentOnly}' : ''}, ${item.pageCount} ${kind.pageNoun}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
              child: ColoredBox(
                color: AppColors.readerBackdrop,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: item.aspectRatio,
                    child: PageImage(
                      asset: item.thumbnailAsset,
                      label: 'Pratinjau ${item.title}',
                      cacheWidth: 600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.title,
                  style: AppText.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${item.pageCount} ${kind.pageNoun}',
                  style: AppText.caption.copyWith(fontFeatures: AppText.tabular),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingVariantCard extends StatelessWidget {
  const _MissingVariantCard({required this.entry, required this.role});

  final MaterialEntry entry;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final String message = role.isTeacher
        ? AppStrings.teacherVariantMissing
        : AppStrings.studentVariantMissing;
    return AppCard(
      identifier: Sid.materialsVariantMissing,
      color: AppColors.warningTint,
      semanticLabel: '${entry.title}. $message',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(
            Icons.hourglass_empty_rounded,
            color: AppColors.warning,
            size: AppSizes.iconLg,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(entry.title, style: AppText.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSpacing.xs),
          Text(message, style: AppText.body.copyWith(color: AppColors.warningText)),
        ],
      ),
    );
  }
}
