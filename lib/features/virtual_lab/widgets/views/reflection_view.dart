import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/format/number_format.dart';
import '../../domain/experiment_mode.dart';
import '../../domain/lab_params.dart';
import '../../domain/parameter_range.dart';
import '../../engine/experiment_controller.dart';
import '../../physics/reflection_model.dart';
import '../../physics/vec2.dart';
import '../../physics/wave_calculator.dart';
import '../../rendering/reflection_painter.dart';
import '../canvas_frame.dart';
import '../help_panel.dart';
import '../lab_section.dart';
import '../lab_summaries.dart';
import '../mode_help.dart';
import '../mode_view.dart';
import '../parameter_slider.dart';
import '../readout_card.dart';
import 'view_helpers.dart';

class ReflectionCanvas extends StatelessWidget {
  const ReflectionCanvas({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final ReflectionParams p = controller.reflection;
        final SpecularPath? path = p.geometry.specularPathTo(p.receiver);
        return CanvasFrame(
          controller: controller,
          summary: describeReflection(p, path, running: controller.isRunning),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              void move(Offset point) {
                controller.setReceiver(
                  ReflectionPainter.viewFor(constraints.biggest).toWorld(point),
                );
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (DragDownDetails d) => move(d.localPosition),
                onPanUpdate: (DragUpdateDetails d) => move(d.localPosition),
                child: GuardedCanvas(
                  repaint: controller.clock,
                  painter: ReflectionPainter(
                    params: p,
                    pulses: controller.pulses,
                    clock: controller.clock,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class ReflectionView extends ModeView {
  const ReflectionView();

  @override
  ExperimentMode get mode => ExperimentMode.reflection;

  @override
  double get canvasAspectRatio => 1.1;

  @override
  HelpContent get help => ModeHelp.reflection;

  @override
  Widget buildCanvas(BuildContext context, ExperimentController controller) =>
      ReflectionCanvas(controller: controller);

  @override
  Widget buildControls(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final ReflectionParams p = controller.reflection;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LabSection(
              title: 'Parameter',
              onHelp: () => showHelpPanel(context, help),
              children: <Widget>[
                const Text('Mode gelombang', style: AppText.cardTitle),
                SegmentedButton<ReflectionWaveMode>(
                  segments: const <ButtonSegment<ReflectionWaveMode>>[
                    ButtonSegment<ReflectionWaveMode>(
                      value: ReflectionWaveMode.continuous,
                      label: Text('Kontinu'),
                      icon: Icon(Icons.waves_rounded),
                    ),
                    ButtonSegment<ReflectionWaveMode>(
                      value: ReflectionWaveMode.pulse,
                      label: Text('Pulsa'),
                      icon: Icon(Icons.radio_button_checked_rounded),
                    ),
                  ],
                  selected: <ReflectionWaveMode>{p.mode},
                  onSelectionChanged: (Set<ReflectionWaveMode> value) =>
                      controller.setReflectionMode(value.single),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: controller.canFirePulse ? controller.firePulse : null,
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text('Kirim Pulsa'),
                  ),
                ),
                ParameterSlider(
                  label: 'Frekuensi',
                  symbol: 'f',
                  value: p.frequency,
                  range: LabRanges.frequency,
                  unit: 'Hz',
                  spokenUnit: 'hertz',
                  onChanged: controller.setReflectionFrequency,
                ),
                ParameterSlider(
                  label: 'Posisi dinding',
                  value: p.wallDistance,
                  range: LabRanges.wallDistance,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: controller.setWallDistance,
                ),
                ParameterSlider(
                  label: 'Orientasi dinding',
                  value: p.wallAngleDegrees,
                  range: LabRanges.wallAngle,
                  unit: '°',
                  spokenUnit: 'derajat',
                  onChanged: controller.setWallAngle,
                ),
                ParameterSlider(
                  label: 'Koefisien pantul',
                  value: p.reflectionCoefficient,
                  range: LabRanges.reflectionCoefficient,
                  unit: '%',
                  spokenUnit: 'persen',
                  onChanged: controller.setReflectionCoefficient,
                ),
              ],
            ),
            gap(),
            LabSection(
              title: 'Penerima',
              children: <Widget>[
                ParameterSlider(
                  label: 'Posisi penerima x',
                  value: p.receiver.x,
                  range: LabRanges.receiverX,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: (double v) => controller.setReceiver(Vec2(v, p.receiver.y)),
                ),
                ParameterSlider(
                  label: 'Posisi penerima y',
                  value: p.receiver.y,
                  range: LabRanges.receiverY,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: (double v) => controller.setReceiver(Vec2(p.receiver.x, v)),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget buildReadouts(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final ReflectionParams p = controller.reflection;
        final SpecularPath? path = p.geometry.specularPathTo(p.receiver);
        const double v = WaveCalculator.soundSpeed;
        String degrees(double radians) => formatFixed(radians * 180 / math.pi, 1);

        return readoutSection(<Widget>[
          ReadoutCard(
            kind: ReadoutKind.configured,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Mode gelombang',
                value: p.mode == ReflectionWaveMode.continuous ? 'Kontinu' : 'Pulsa',
              ),
              ReadoutItem(label: 'Frekuensi (f)', value: formatInteger(p.frequency), unit: 'Hz'),
              ReadoutItem(
                label: 'Posisi dinding',
                value: formatFixed(p.wallDistance, 2),
                unit: 'm',
              ),
              ReadoutItem(
                label: 'Orientasi dinding',
                value: formatInteger(p.wallAngleDegrees),
                unit: '°',
              ),
              ReadoutItem(
                label: 'Koefisien pantul',
                value: formatInteger(p.reflectionCoefficient),
                unit: '%',
              ),
            ],
          ),
          ReadoutCard(
            kind: ReadoutKind.calculated,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Sudut datang (θᵢ)',
                value: path == null ? '—' : degrees(path.incidenceAngle),
                unit: path == null ? null : '°',
                formula: 'terhadap garis normal',
              ),
              ReadoutItem(
                label: 'Sudut pantul (θᵣ)',
                value: path == null ? '—' : degrees(path.reflectionAngle),
                unit: path == null ? null : '°',
                formula: path == null ? null : 'θᵢ = θᵣ',
              ),
              ReadoutItem(
                label: 'Jarak tempuh pantulan',
                value: path == null ? '—' : formatSignificant(path.totalLength),
                unit: path == null ? null : 'm',
                formula: '|S′R|',
              ),
              ReadoutItem(
                label: 'Waktu tiba pantulan',
                value: path == null ? '—' : milliseconds(path.arrivalTime(v)),
                unit: path == null ? null : 'ms',
                formula: 'jarak / v',
              ),
              ReadoutItem(
                label: 'Waktu tiba langsung',
                value: milliseconds(p.receiver.distanceTo(Vec2.zero) / v),
                unit: 'ms',
              ),
            ],
            footer: path == null
                ? Text(
                    'Tidak ada pantulan spekular ke penerima: titik pantul berada di luar ujung dinding.',
                    style: AppText.caption.copyWith(color: AppColors.textPrimary),
                  )
                : const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text('Model ideal aktif: θᵢ = θᵣ', style: AppText.caption),
                  ),
          ),
        ]);
      },
    );
  }
}
