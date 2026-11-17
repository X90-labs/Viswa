import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text.dart';

class _RingThumbShape extends SliderComponentShape {
  const _RingThumbShape();

  static const double _radius = AppSizes.sliderThumb / 2;
  static const double _ring = 2;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.fromRadius(_radius + _ring);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;
    canvas.drawCircle(center, _radius + _ring, Paint()..color = AppColors.white);
    canvas.drawCircle(center, _radius, Paint()..color = sliderTheme.thumbColor ?? AppColors.deep);
  }
}

abstract final class AppTheme {
  static const ColorScheme _scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.deep,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.ice,
    onPrimaryContainer: AppColors.deep,
    secondary: AppColors.primary,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.ice,
    onSecondaryContainer: AppColors.deep,
    tertiary: AppColors.light,
    onTertiary: AppColors.textPrimary,
    error: AppColors.error,
    onError: AppColors.white,
    errorContainer: AppColors.errorTint,
    onErrorContainer: AppColors.error,
    surface: AppColors.background,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: AppColors.white,
    surfaceContainerLow: AppColors.white,
    surfaceContainer: AppColors.ice,
    surfaceContainerHigh: AppColors.ice,
    surfaceContainerHighest: AppColors.blue100,
    scrim: AppColors.textPrimary,
  );

  static const TextTheme _textTheme = TextTheme(
    displayLarge: AppText.display,
    displayMedium: AppText.display,
    displaySmall: AppText.display,
    headlineLarge: AppText.pageTitle,
    headlineMedium: AppText.pageTitle,
    headlineSmall: AppText.sectionTitle,
    titleLarge: AppText.sectionTitle,
    titleMedium: AppText.cardTitle,
    titleSmall: AppText.cardTitle,
    bodyLarge: AppText.bodyLarge,
    bodyMedium: AppText.body,
    bodySmall: AppText.caption,
    labelLarge: AppText.button,
    labelMedium: AppText.caption,
    labelSmall: AppText.caption,
  );

  static WidgetStateProperty<Color?> _fill({
    required Color base,
    required Color pressed,
    Color disabled = AppColors.disabledFill,
  }) => WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
    if (states.contains(WidgetState.disabled)) return disabled;
    if (states.contains(WidgetState.pressed)) return pressed;
    return base;
  });

  static WidgetStateProperty<Color?> _foreground(Color enabled) =>
      WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.disabled) ? AppColors.disabledText : enabled,
      );

  static WidgetStateProperty<Color?> _overlay(Color tint) =>
      WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (states.contains(WidgetState.focused) || states.contains(WidgetState.hovered)) {
          return tint.withValues(alpha: 0.08);
        }
        if (states.contains(WidgetState.pressed)) return tint.withValues(alpha: 0.12);
        return null;
      });

  static const RoundedRectangleBorder _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
  );

  static ThemeData light() {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      colorScheme: _scheme,
      fontFamily: AppText.fontFamily,
      textTheme: _textTheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      focusColor: AppColors.deep.withValues(alpha: 0.12),
      dividerColor: AppColors.border,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: AppSizes.appBar,
        titleTextStyle: AppText.pageTitle,
        iconTheme: IconThemeData(color: AppColors.deep, size: AppSizes.iconMd),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.bottomNav,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.ice,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) => IconThemeData(
            size: AppSizes.iconMd,
            color: states.contains(WidgetState.selected) ? AppColors.deep : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? AppText.caption.copyWith(fontWeight: FontWeight.w800, color: AppColors.deep)
              : AppText.caption,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.background,
        indicatorColor: AppColors.ice,
        indicatorShape: const StadiumBorder(),
        minWidth: AppSizes.navRail,
        selectedIconTheme: const IconThemeData(color: AppColors.deep, size: AppSizes.iconMd),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textSecondary,
          size: AppSizes.iconMd,
        ),
        selectedLabelTextStyle: AppText.caption.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.deep,
        ),
        unselectedLabelTextStyle: AppText.caption,
        labelType: NavigationRailLabelType.all,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: AppSizes.sliderTrack,
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.light,
        disabledActiveTrackColor: AppColors.disabledText,
        disabledInactiveTrackColor: AppColors.disabledFill,
        thumbColor: AppColors.deep,
        disabledThumbColor: AppColors.disabledText,
        overlayColor: AppColors.deep.withValues(alpha: 0.12),
        thumbShape: const _RingThumbShape(),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: AppSizes.touchMin / 2),
        trackShape: const RoundedRectSliderTrackShape(),
        showValueIndicator: ShowValueIndicator.never,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(64, AppSizes.buttonHeight)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(_buttonShape),
          textStyle: const WidgetStatePropertyAll<TextStyle>(AppText.button),
          backgroundColor: _fill(base: AppColors.deep, pressed: AppColors.blue800),
          foregroundColor: _foreground(AppColors.white),
          overlayColor: _overlay(AppColors.primary),
          side: WidgetStateProperty.resolveWith<BorderSide?>(
            (Set<WidgetState> states) => states.contains(WidgetState.focused)
                ? const BorderSide(color: AppColors.light, width: 3)
                : null,
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(64, AppSizes.buttonHeight)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(_buttonShape),
          textStyle: const WidgetStatePropertyAll<TextStyle>(AppText.button),
          foregroundColor: _foreground(AppColors.deep),
          overlayColor: _overlay(AppColors.primary),
          side: WidgetStateProperty.resolveWith<BorderSide>((Set<WidgetState> states) {
            if (states.contains(WidgetState.disabled)) {
              return const BorderSide(color: AppColors.disabledFill, width: 1.5);
            }
            if (states.contains(WidgetState.focused)) {
              return const BorderSide(color: AppColors.deep, width: 2.5);
            }
            if (states.contains(WidgetState.pressed)) {
              return const BorderSide(color: AppColors.blue700, width: 1.5);
            }
            return const BorderSide(color: AppColors.primary, width: 1.5);
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(64, AppSizes.touchMin)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(_buttonShape),
          textStyle: const WidgetStatePropertyAll<TextStyle>(AppText.button),
          foregroundColor: _foreground(AppColors.deep),
          overlayColor: _overlay(AppColors.primary),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppSizes.touchMin, AppSizes.touchMin),
          ),
          foregroundColor: _foreground(AppColors.deep),
          overlayColor: _overlay(AppColors.primary),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppSizes.touchMin, AppSizes.touchMin),
          ),
          textStyle: const WidgetStatePropertyAll<TextStyle>(AppText.button),
          backgroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) =>
                states.contains(WidgetState.selected) ? AppColors.deep : AppColors.white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) => states.contains(WidgetState.disabled)
                ? AppColors.disabledText
                : (states.contains(WidgetState.selected) ? AppColors.white : AppColors.deep),
          ),
          side: const WidgetStatePropertyAll<BorderSide>(BorderSide(color: AppColors.borderStrong)),
          overlayColor: _overlay(AppColors.primary),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.white,
        modalBarrierColor: AppColors.scrim,
        showDragHandle: true,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.deep,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: AppText.button.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppText.button.copyWith(fontWeight: FontWeight.w500),
        indicatorColor: AppColors.deep,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: AppColors.border,
        overlayColor: _overlay(AppColors.primary),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? AppColors.deep : AppColors.white,
        ),
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? AppColors.white : AppColors.borderStrong,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? AppColors.deep : AppColors.borderStrong,
        ),
        thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? const Icon(Icons.check_rounded, size: 16, color: AppColors.deep)
              : null,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: AppText.body,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.ice,
        linearMinHeight: 4,
      ),
    );
  }
}

abstract final class AppButtons {
  static ButtonStyle tonal() => ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) return AppColors.disabledFill;
      if (states.contains(WidgetState.pressed)) return AppColors.blue100;
      return AppColors.ice;
    }),
    foregroundColor: WidgetStateProperty.resolveWith<Color?>(
      (Set<WidgetState> states) =>
          states.contains(WidgetState.disabled) ? AppColors.disabledText : AppColors.deep,
    ),
    side: WidgetStateProperty.resolveWith<BorderSide?>(
      (Set<WidgetState> states) => states.contains(WidgetState.focused)
          ? const BorderSide(color: AppColors.deep, width: 2.5)
          : null,
    ),
  );
}
