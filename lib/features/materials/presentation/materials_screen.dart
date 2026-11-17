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
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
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
                Tab(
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
    return AsyncContent<MaterialManifest>(
      key: ValueKey<MaterialKind>(kind),
      load: () => services.materials.load(kind, refresh: true),
      skeleton: const CardListSkeleton(count: 3, cardHeight: 220),
      errorTitle: 'Daftar materi tidak dapat dimuat',
      errorMessage: AppStrings.assetError,
      builder: (BuildContext context, MaterialManifest manifest) {
        if (manifest.items.isEmpty) {
          return EmptyState(
            icon: kind == MaterialKind.ppt ? Icons.slideshow_outlined : Icons.assignment_outlined,
            title: 'Materi belum tersedia',
            message: kind == MaterialKind.ppt
                ? 'Belum ada materi PPT yang dipasang pada aplikasi ini.'
                : 'Belum ada LKPD yang dipasang pada aplikasi ini.',
          );
        }
        final int columns = switch (context.windowClass) {
          WindowClass.compact => 1,
          WindowClass.medium => 2,
          WindowClass.expanded => 3,
        };
        return GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            mainAxisExtent: kind == MaterialKind.ppt ? 292 : 360,
          ),
          itemCount: manifest.items.length,
          itemBuilder: (BuildContext context, int index) =>
              MaterialCard(item: manifest.items[index], kind: kind),
        );
      },
    );
  }
}

class MaterialCard extends StatelessWidget {
  const MaterialCard({super.key, required this.item, required this.kind});

  final MaterialItem item;
  final MaterialKind kind;

  void _open(BuildContext context) {
    final Widget screen = kind == MaterialKind.ppt
        ? MaterialDetailScreen(item: item)
        : PageReaderScreen(item: item, kind: kind);
    Navigator.of(context).push(appRoute<void>((BuildContext context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => _open(context),
      semanticLabel: '${item.title}, ${item.pageCount} ${kind.pageNoun}',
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
