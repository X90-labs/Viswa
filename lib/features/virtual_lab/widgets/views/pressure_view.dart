import 'package:flutter/material.dart';

import '../../../../core/design/app_text.dart';
import '../../../../core/format/number_format.dart';
import '../../domain/experiment_mode.dart';
import '../../domain/lab_params.dart';
import '../../domain/lab_world.dart';
import '../../domain/parameter_range.dart';
import '../../engine/experiment_controller.dart';
import '../../physics/pressure_model.dart';
import '../../rendering/pressure_painter.dart';
import '../canvas_frame.dart';
import '../help_panel.dart';
import '../lab_section.dart';
import '../lab_summaries.dart';
import '../mode_help.dart';
import '../mode_view.dart';
import '../parameter_slider.dart';
import '../readout_card.dart';
import 'view_helpers.dart';

class PressureCanvas extends StatelessWidget {
  const PressureCanvas({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final PressureParams p = controller.pressure;
        return CanvasFrame(
          controller: controller,
          summary: describePressure(p, running: controller.isRunning),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              void move(Offset point) {
                controller.setProbeX(PressureLayout(constraints.biggest).pxToX(point.dx));
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (DragDownDetails d) => move(d.localPosition),
                onPanUpdate: (DragUpdateDetails d) => move(d.localPosition),
                child: GuardedCanvas(
                  repaint: controller.clock,
                  painter: PressurePainter(params: p, clock: controller.clock),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class PressureView extends ModeView {
  const PressureView();

  @override
  ExperimentMode get mode => ExperimentMode.airPressure;

  @override
  double get canvasAspectRatio => 1.05;

  @override
  HelpContent get help => ModeHelp.airPressure;

  @override
  Widget buildCanvas(BuildContext context, ExperimentController controller) =>
      PressureCanvas(controller: controller);

  @override
  Widget buildControls(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final PressureParams p = controller.pressure;
        return LabSection(
          title: 'Parameter',
          onHelp: () => showHelpPanel(context, help),
          children: <Widget>[
            ParameterSlider(
              label: 'Frekuensi',
              symbol: 'f',
              value: p.frequency,
              range: LabRanges.frequency,
              unit: 'Hz',
              spokenUnit: 'hertz',
              onChanged: controller.setPressureFrequency,
            ),
            ParameterSlider(
              label: 'Amplitudo',
              symbol: 'A',
              value: p.amplitude,
              range: LabRanges.amplitude,
              unit: '%',
              spokenUnit: 'persen',
              onChanged: controller.setPressureAmplitude,
            ),
            ParameterSlider(
              label: 'Posisi probe',
              value: p.probeX,
              range: LabRanges.probePosition,
              unit: 'm',
              spokenUnit: 'meter',
              decimals: 2,
              onChanged: controller.setProbeX,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: p.showParticlePaths,
              onChanged: controller.setShowParticlePaths,
              title: const Text('Tampilkan lintasan partikel', style: AppText.cardTitle),
              subtitle: const Text(
                'Garis tebal menunjukkan rentang gerak partikel penanda.',
                style: AppText.caption,
              ),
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
        final PressureParams p = controller.pressure;
        final PressureModel model = p.model;
        return readoutSection(<Widget>[
          ReadoutCard(
            kind: ReadoutKind.configured,
            items: <ReadoutItem>[
              ReadoutItem(label: 'Frekuensi (f)', value: formatInteger(p.frequency), unit: 'Hz'),
              ReadoutItem(label: 'Amplitudo (A)', value: formatInteger(p.amplitude), unit: '%'),
              soundSpeedItem(),
            ],
          ),
          ReadoutCard(
            kind: ReadoutKind.calculated,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Panjang gelombang (λ)',
                value: formatSignificant(model.wavelength),
                unit: 'm',
                formula: 'λ = v / f',
              ),
              ReadoutItem(
                label: 'Periode (T)',
                value: milliseconds(model.period),
                unit: 'ms',
                formula: 'T = 1 / f',
              ),
            ],
          ),
          ListenableBuilder(
            listenable: controller.clock,
            builder: (BuildContext context, Widget? child) {
              final double pressure = model.relativePressurePercent(
                p.probeX,
                controller.clock.physicalSeconds,
              );
              return ReadoutCard(
                kind: ReadoutKind.observed,
                items: <ReadoutItem>[
                  ReadoutItem(
                    label: 'Tekanan relatif di probe',
                    value: '${pressure > 0.05 ? '+' : ''}${formatFixed(pressure, 0)}',
                    unit: '%',
                    formula: 'terhadap tekanan setimbang',
                  ),
                  ReadoutItem(
                    label: 'Posisi probe',
                    value: formatFixed(p.probeX, 2),
                    unit: 'm',
                    formula: 'dari 0 sampai ${formatFixed(LabWorld.tubeLength, 1)} m',
                  ),
                ],
              );
            },
          ),
        ]);
      },
    );
  }
}
