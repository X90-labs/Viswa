import 'package:flutter/material.dart';

import '../../core/design/app_spacing.dart';
import '../../core/layout/window_class.dart';

Route<T> appRoute<T>(WidgetBuilder builder, {String? name}) {
  return PageRouteBuilder<T>(
    settings: RouteSettings(name: name),
    transitionDuration: AppMotion.page,
    reverseTransitionDuration: AppMotion.page,
    pageBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondary) =>
        builder(context),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) {
          if (context.reducedMotion) return child;
          final Animation<double> curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.pageCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
              child: child,
            ),
          );
        },
  );
}
