import 'package:flutter/animation.dart';

abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;

  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;
  static const double giant = 64;
}

abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

abstract final class AppSizes {
  static const double touchMin = 48;
  static const double buttonHeight = 48;
  static const double buttonHeightLarge = 56;
  static const double iconSm = 20;
  static const double iconMd = 24;
  static const double iconLg = 32;
  static const double chipHeight = 40;
  static const double sliderThumb = 24;
  static const double sliderTrack = 6;
  static const double bottomNav = 72;
  static const double navRail = 80;
  static const double appBar = 56;
  static const double canvasMinHeight = 240;
  static const double logoHeader = 32;
  static const double logoMin = 28;
  static const double logoSafeArea = 12;
  static const double optionMinHeight = 56;
  static const double optionBadge = 32;
  static const double questionGridCell = 40;
  static const double readerMaxContentWidth = 960;
}

abstract final class AppBreakpoints {
  static const double medium = 600;
  static const double expanded = 840;
}

abstract final class AppMotion {
  static const instant = Duration.zero;
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 320);
  static const page = Duration(milliseconds: 280);

  static const Curve fastCurve = Curves.easeOut;
  static const Curve normalCurve = Curves.easeInOutCubic;
  static const Curve slowCurve = Curves.easeOutCubic;
  static const Curve pageCurve = Curves.fastOutSlowIn;

  static Duration resolve(Duration duration, {required bool reducedMotion}) =>
      reducedMotion ? instant : duration;
}
