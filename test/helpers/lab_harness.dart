import 'dart:ui' as ui;

import 'package:app/core/design/app_theme.dart';
import 'package:app/features/virtual_lab/engine/experiment_controller.dart';
import 'package:app/features/virtual_lab/widgets/lab_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_audio_engine.dart';

class LabHandle {
  LabHandle(this.controller, this.audio);

  final ExperimentController controller;
  final FakeAudioEngine audio;
}

Future<LabHandle> pumpLab(
  WidgetTester tester, {
  ui.Size size = const ui.Size(412, 1400),
  double textScale = 1.0,
  FakeAudioEngine? audio,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final FakeAudioEngine engine = audio ?? FakeAudioEngine();
  final ExperimentController controller = ExperimentController(vsync: tester, audio: engine);
  addTearDown(() {
    controller.clock.pause();
  });

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: LabScreen(controller: controller),
    ),
  );
  if (settle) await tester.pump();
  return LabHandle(controller, engine);
}

Future<void> disposeLab(WidgetTester tester, LabHandle handle) async {
  handle.controller.clock.pause();
  await tester.pumpWidget(const SizedBox.shrink());
  handle.controller.dispose();
}
