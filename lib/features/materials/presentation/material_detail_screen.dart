import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../shared/widgets/app_route.dart';
import '../domain/material_models.dart';
import 'page_reader.dart';

class MaterialDetailScreen extends StatelessWidget {
  const MaterialDetailScreen({super.key, required this.item});

  final MaterialItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.readerMaxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  appRoute<void>(
                    (BuildContext context) => PageReaderScreen(item: item, kind: MaterialKind.ppt),
                  ),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Buka'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.readerMaxContentWidth),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: ColoredBox(
                    color: AppColors.readerBackdrop,
                    child: AspectRatio(
                      aspectRatio: item.aspectRatio,
                      child: PageImage(
                        asset: item.thumbnailAsset,
                        label: 'Pratinjau ${item.title}',
                        cacheWidth: 900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Semantics(header: true, child: Text(item.title, style: AppText.pageTitle)),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.slideshow_rounded,
                      size: AppSizes.iconSm,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${item.pageCount} slide',
                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                if (item.description.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  Text(item.description, style: AppText.bodyLarge),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
