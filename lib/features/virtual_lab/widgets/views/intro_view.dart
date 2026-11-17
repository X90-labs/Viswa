import 'package:flutter/material.dart';

import '../../../../core/format/number_format.dart';
import '../../domain/experiment_mode.dart';
import '../../domain/lab_params.dart';
import '../../domain/parameter_range.dart';
import '../../engine/experiment_controller.dart';
import '../../physics/wave_equation.dart';
import '../../rendering/intro_painter.dart';
import '../canvas_frame.dart';
import '../help_panel.dart';
import '../lab_section.dart';
import '../lab_summaries.dart';
import '../mode_help.dart';
import '../mode_view.dart';
import '../parameter_slider.dart';
import '../readout_card.dart';
import 'view_helpers.dart';

class IntroView extends ModeView {
  const IntroView();

  @override
  ExperimentMode get mode => ExperimentMode.intro;

  @override
  double get canvasAspectRatio => 1.45;

  @override
  HelpContent get help => ModeHelp.intro;

  @override
  Widget buildCanvas(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) => CanvasFrame(
        controller: controller,
        summary: describeIntro(controller.intro, running: controller.isRunning),
        child: GuardedCanvas(
          repaint: controller.clock,
          painter: IntroWavePainter(params: controller.intro, clock: controller.clock),
        ),
      ),
    );
  }

  @override
  Widget buildControls(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final IntroParams p = controller.intro;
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
              onChanged: controller.setIntroFrequency,
            ),
            ParameterSlider(
              label: 'Amplitudo',
              symbol: 'A',
              value: p.amplitude,
              range: LabRanges.amplitude,
              unit: '%',
              spokenUnit: 'persen',
              onChanged: controller.setIntroAmplitude,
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
        final IntroParams p = controller.intro;
        final WaveEquation wave = p.equation;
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
                label: 'Periode (T)',
                value: milliseconds(wave.period),
                unit: 'ms',
                formula: 'T = 1 / f',
              ),
              ReadoutItem(
                label: 'Panjang gelombang (λ)',
                value: formatSignificant(wave.wavelength),
                unit: 'm',
                formula: 'λ = v / f',
              ),
              ReadoutItem(
                label: 'Frekuensi sudut (ω)',
                value: formatSignificant(wave.angularFrequency),
                unit: 'rad/s',
                formula: 'ω = 2πf',
              ),
              ReadoutItem(
                label: 'Bilangan gelombang (k)',
                value: formatSignificant(wave.waveNumber),
                unit: 'rad/m',
                formula: 'k = 2π / λ',
              ),
            ],
          ),
        ]);
      },
    );
  }
}
