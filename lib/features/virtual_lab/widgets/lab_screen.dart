import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/app_spacing.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/deferred_build.dart';
import '../../../shared/widgets/skeleton.dart';
import '../domain/experiment_mode.dart';
import '../engine/experiment_controller.dart';
import 'canvas_frame.dart';
import 'help_panel.dart';
import 'mode_help.dart';
import 'mode_selector.dart';
import 'mode_view.dart';
import 'playback_bar.dart';
import 'views/intro_view.dart';
import 'views/measure_view.dart';
import 'views/pressure_view.dart';
import 'views/reflection_view.dart';
import 'views/two_sources_view.dart';

const Map<ExperimentMode, ModeView> kModeViews = <ExperimentMode, ModeView>{
  ExperimentMode.intro: IntroView(),
  ExperimentMode.measure: MeasureView(),
  ExperimentMode.twoSources: TwoSourcesView(),
  ExperimentMode.reflection: ReflectionView(),
  ExperimentMode.airPressure: PressureView(),
};

class LabScreen extends StatelessWidget {
  const LabScreen({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navLab),
        actions: <Widget>[
          ListenableBuilder(
            listenable: controller,
            builder: (BuildContext context, Widget? child) => IconButton(
              onPressed: () => showHelpPanel(context, ModeHelp.of(controller.mode)),
              tooltip: 'Bantuan mode ${controller.mode.label}',
              icon: const Icon(Icons.info_outline_rounded),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: DeferredBuild(
        skeleton: const LabSkeleton(),
        builder: (BuildContext context) => LabBody(controller: controller),
      ),
    );
  }
}

class LabBody extends StatelessWidget {
  const LabBody({super.key, required this.controller});

  final ExperimentController controller;

  static const double _pinnedMinHeight = 620;
  static const double _gutter = AppSpacing.lg;
  static const double _wideMinCanvas = 180;

  double _canvasHeight(BuildContext context, ModeView view, double width, double maxHeight) {
    final double natural = width / view.canvasAspectRatio + CanvasFrame.statusStripHeight(context);
    final double ceiling = math.max(AppSizes.canvasMinHeight, maxHeight);
    return math.min(math.max(natural, AppSizes.canvasMinHeight), ceiling);
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space): controller.togglePlay,
        const SingleActivator(LogicalKeyboardKey.keyR): controller.reset,
      },
      child: Focus(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final WindowClass windowClass = WindowClass.fromWidth(constraints.maxWidth);
            return ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, Widget? child) {
                final ModeView view = kModeViews[controller.mode]!;
                final Widget selector = ModeSelector(
                  selected: controller.mode,
                  onSelected: controller.selectMode,
                );
                return KeyedSubtree(
                  key: ValueKey<ExperimentMode>(controller.mode),
                  child: windowClass.isCompact
                      ? _compact(context, constraints, view, selector)
                      : _wide(context, constraints, windowClass, view, selector),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _compact(BuildContext context, BoxConstraints c, ModeView view, Widget selector) {
    final bool pinned =
        c.maxHeight >= _pinnedMinHeight && MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final double canvasHeight = _canvasHeight(
      context,
      view,
      c.maxWidth - _gutter * 2,
      c.maxHeight * 0.42,
    );

    final Widget canvas = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter, vertical: AppSpacing.sm),
      child: SizedBox(height: canvasHeight, child: view.buildCanvas(context, controller)),
    );
    final Widget playback = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter),
      child: PlaybackBar(controller: controller),
    );
    final List<Widget> below = <Widget>[
      view.buildControls(context, controller),
      const SizedBox(height: AppSpacing.xxl),
      view.buildReadouts(context, controller),
      const SizedBox(height: AppSpacing.xxxl),
    ];

    if (pinned) {
      return Column(
        children: <Widget>[
          const SizedBox(height: AppSpacing.xs),
          selector,
          canvas,
          playback,
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(_gutter, AppSpacing.sm, _gutter, 0),
              children: below,
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      children: <Widget>[
        selector,
        canvas,
        playback,
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _gutter),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: below),
        ),
      ],
    );
  }

  Widget _wide(
    BuildContext context,
    BoxConstraints c,
    WindowClass windowClass,
    ModeView view,
    Widget selector,
  ) {
    final bool expanded = windowClass == WindowClass.expanded;
    final int leftFlex = expanded ? 65 : 60;
    final int rightFlex = 100 - leftFlex;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: <Widget>[
        const SizedBox(height: AppSpacing.xs),
        selector,
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints row) {
              final double leftWidth = row.maxWidth * leftFlex / 100 - _gutter * 2;
              final double natural =
                  leftWidth / view.canvasAspectRatio + CanvasFrame.statusStripHeight(context);
              final double room = row.maxHeight - _gutter * 2 - bottomInset;
              final double playbackRow =
                  AppSpacing.md +
                  MediaQuery.textScalerOf(context).scale(AppSizes.buttonHeightLarge);
              final bool split = room - playbackRow < _wideMinCanvas;
              final double canvasHeight = math.max(
                _wideMinCanvas,
                math.min(natural, split ? room : room - playbackRow),
              );
              final Widget playback = PlaybackBar(controller: controller);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: leftFlex,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        _gutter,
                        _gutter,
                        _gutter,
                        _gutter + bottomInset,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            height: canvasHeight,
                            child: view.buildCanvas(context, controller),
                          ),
                          if (!split) ...<Widget>[const SizedBox(height: AppSpacing.md), playback],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: rightFlex,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        0,
                        _gutter,
                        _gutter,
                        AppSpacing.xxxl + bottomInset,
                      ),
                      children: <Widget>[
                        if (split) ...<Widget>[playback, const SizedBox(height: AppSpacing.xxl)],
                        view.buildControls(context, controller),
                        const SizedBox(height: AppSpacing.xxl),
                        view.buildReadouts(context, controller),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
