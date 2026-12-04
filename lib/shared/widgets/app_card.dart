import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_shadows.dart';
import '../../core/design/app_spacing.dart';
import 'focus_ring.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.hero = false,
    this.semanticLabel,
    this.color,
    this.identifier,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool hero;
  final String? semanticLabel;
  final Color? color;
  final String? identifier;

  @override
  Widget build(BuildContext context) {
    final double radius = hero ? AppRadius.xl : AppRadius.lg;
    final BorderRadius borderRadius = BorderRadius.circular(radius);

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: hero ? null : (color ?? AppColors.white),
        gradient: hero
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[AppColors.ice, AppColors.white],
              )
            : null,
        borderRadius: borderRadius,
        border: Border.all(color: AppColors.border),
        boxShadow: hero ? AppShadows.level2 : AppShadows.level1,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (onTap != null) {
      content = FocusRing(radius: radius, child: content);
    }
    if (semanticLabel != null) {
      content = Semantics(
        container: true,
        button: onTap != null,
        label: semanticLabel,
        identifier: identifier,
        excludeSemantics: true,
        onTap: onTap,
        child: content,
      );
    } else if (identifier != null) {
      content = Semantics(identifier: identifier, container: true, child: content);
    }
    return content;
  }
}
