import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import 'mode_help.dart';

Future<void> showHelpPanel(BuildContext context, HelpContent content) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    barrierLabel: 'Tutup bantuan',
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (BuildContext sheetContext) => HelpPanel(content: content),
  );
}

class HelpPanel extends StatelessWidget {
  const HelpPanel({super.key, required this.content});

  final HelpContent content;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Semantics(
          container: true,
          label: 'Bantuan ${content.title}',
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxl + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Bantuan: ${content.title}', style: AppText.pageTitle),
                const SizedBox(height: AppSpacing.lg),
                const _Heading('Tujuan'),
                Text(content.purpose, style: AppText.bodyLarge),
                const SizedBox(height: AppSpacing.lg),
                const _Heading('Cara pakai'),
                for (int i = 0; i < content.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${i + 1}.',
                            style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Expanded(child: Text(content.steps[i], style: AppText.body)),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                const _Heading('Persamaan'),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (final String equation in content.equations)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                            child: Text(
                              equation,
                              style: AppText.body.copyWith(
                                fontFeatures: AppText.tabular,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (content.notes.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  const _Heading('Catatan'),
                  for (final String note in content.notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(note, style: AppText.body),
                    ),
                ],
                const SizedBox(height: AppSpacing.lg),
                const _Heading('Batasan model'),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Icon(Icons.info_rounded, color: AppColors.deep),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(content.limitation, style: AppText.body)),
                      ],
                    ),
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

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(header: true, child: Text(text, style: AppText.sectionTitle)),
    );
  }
}
