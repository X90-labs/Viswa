import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/strings.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Semantics(
            container: true,
            label: '$title. $message',
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DecoratedBox(
                    decoration: const BoxDecoration(color: AppColors.ice, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Icon(icon, size: 40, color: AppColors.deep),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(title, style: AppText.sectionTitle, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    style: AppText.body.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  if (actionLabel != null && onAction != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xl),
                    OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorState extends StatefulWidget {
  const ErrorState({
    super.key,
    required this.title,
    this.message = AppStrings.genericError,
    this.detail,
    this.onRetry,
    this.compact = false,
  });

  final String title;
  final String message;
  final String? detail;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> {
  bool _showDetail = false;

  @override
  Widget build(BuildContext context) {
    final double iconSize = widget.compact ? 32 : 48;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(widget.compact ? AppSpacing.lg : AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Semantics(
                liveRegion: true,
                container: true,
                label: '${widget.title}. ${widget.message}',
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.error_rounded, size: iconSize, color: AppColors.error),
                    const SizedBox(height: AppSpacing.md),
                    Text(widget.title, style: AppText.sectionTitle, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.message,
                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              if (widget.onRetry != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: widget.onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(AppStrings.retry),
                ),
              ],
              if (widget.detail != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => setState(() => _showDetail = !_showDetail),
                  child: Text(_showDetail ? AppStrings.hideDetail : AppStrings.showDetail),
                ),
                if (_showDetail)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.ice,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: SelectableText(
                      widget.detail!,
                      style: AppText.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
