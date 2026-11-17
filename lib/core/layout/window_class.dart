import 'package:flutter/widgets.dart';

import '../design/app_spacing.dart';

enum WindowClass {
  compact,
  medium,
  expanded;

  static WindowClass fromWidth(double width) {
    if (width >= AppBreakpoints.expanded) return WindowClass.expanded;
    if (width >= AppBreakpoints.medium) return WindowClass.medium;
    return WindowClass.compact;
  }

  bool get isCompact => this == WindowClass.compact;
}

extension WindowClassContext on BuildContext {
  WindowClass get windowClass => WindowClass.fromWidth(MediaQuery.sizeOf(this).width);

  bool get reducedMotion => MediaQuery.disableAnimationsOf(this);
}
