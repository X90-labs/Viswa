import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/format/number_format.dart';
import '../../domain/experiment_mode.dart';
import '../../domain/lab_params.dart';
import '../../domain/parameter_range.dart';
import '../../engine/experiment_controller.dart';
import '../../physics/interference_model.dart';
import '../../physics/vec2.dart';
import '../../rendering/interference_painter.dart';
import '../canvas_frame.dart';
import '../help_panel.dart';
import '../lab_section.dart';
import '../lab_summaries.dart';
import '../mode_help.dart';
import '../mode_view.dart';
import '../parameter_slider.dart';
import '../readout_card.dart';
import 'view_helpers.dart';

class TwoSourcesCanvas extends StatelessWidget {
  const TwoSourcesCanvas({super.key, required this.controller});

  final ExperimentController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final TwoSourcesParams p = controller.twoSources;
        final InterferenceReading reading = p.model.read(
          p.listener,
          controller.clock.physicalSeconds,
        );
        return CanvasFrame(
          controller: controller,
          summary: describeTwoSources(p, reading, running: controller.isRunning),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              void move(Offset point) {
                controller.setListener(
                  InterferencePainter.viewFor(constraints.biggest).toWorld(point),
                );
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (DragDownDetails d) => move(d.localPosition),
                onPanUpdate: (DragUpdateDetails d) => move(d.localPosition),
                child: GuardedCanvas(
                  repaint: controller.clock,
                  painter: InterferencePainter(params: p, clock: controller.clock),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ProbeCard extends StatelessWidget {
  const _ProbeCard({required this.controller});

  final ExperimentController controller;

  IconData _icon(InterferenceKind kind) {
    switch (kind) {
      case InterferenceKind.constructive:
        return Icons.circle;
      case InterferenceKind.destructive:
        return Icons.close_rounded;
      case InterferenceKind.partial:
        return Icons.contrast_rounded;
    }
  }

  String _label(InterferenceKind kind) {
    switch (kind) {
      case InterferenceKind.constructive:
        return 'Konstruktif';
      case InterferenceKind.destructive:
        return 'Destruktif';
      case InterferenceKind.partial:
        return 'Sebagian';
    }
  }

  @override
  Widget build(BuildContext context) {
    final TwoSourcesParams p = controller.twoSources;
    final InterferenceModel model = p.model;
    final Listenable listenable = model.sameFrequency
        ? controller
        : Listenable.merge(<Listenable>[controller, controller.clock]);
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, Widget? child) {
        final InterferenceReading r = model.read(p.listener, controller.clock.physicalSeconds);
        return ReadoutCard(
          kind: ReadoutKind.observed,
          items: <ReadoutItem>[
            ReadoutItem(
              label: 'Jarak ke S₁ (r₁)',
              value: formatFixed(r.distanceToFirst, 2),
              unit: 'm',
            ),
            ReadoutItem(
              label: 'Jarak ke S₂ (r₂)',
              value: formatFixed(r.distanceToSecond, 2),
              unit: 'm',
            ),
            ReadoutItem(
              label: 'Selisih lintasan (Δr)',
              value: formatFixed(r.pathDifference, 2),
              unit: 'm',
              formula: 'Δr = |r₁ − r₂|',
            ),
            ReadoutItem(
              label: 'Selisih lintasan terhadap λ (Δr/λ)',
              value: r.pathDifferenceInWavelengths == null
                  ? '—'
                  : formatFixed(r.pathDifferenceInWavelengths!, 2),
              formula: r.pathDifferenceInWavelengths == null ? 'hanya bila f₁ = f₂' : null,
            ),
            ReadoutItem(label: 'Jenis interferensi', value: _label(r.kind), leading: _icon(r.kind)),
            ReadoutItem(
              label: 'Rasio amplitudo resultan',
              value: formatFixed(r.amplitudeRatio * 100, 0),
              unit: '%',
              formula: 'terhadap A₁ + A₂',
            ),
          ],
        );
      },
    );
  }
}

class TwoSourcesView extends ModeView {
  const TwoSourcesView();

  @override
  ExperimentMode get mode => ExperimentMode.twoSources;

  @override
  double get canvasAspectRatio => 1.15;

  @override
  HelpContent get help => ModeHelp.twoSources;

  @override
  Widget buildCanvas(BuildContext context, ExperimentController controller) =>
      TwoSourcesCanvas(controller: controller);

  @override
  Widget buildControls(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final TwoSourcesParams p = controller.twoSources;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LabSection(
              title: 'Parameter',
              onHelp: () => showHelpPanel(context, help),
              children: <Widget>[
                ParameterSlider(
                  label: 'Jarak sumber',
                  symbol: 'd',
                  value: p.separation,
                  range: LabRanges.sourceDistance,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: controller.setSeparation,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.linkFrequencies,
                  onChanged: controller.setLinkFrequencies,
                  title: const Text('Samakan frekuensi', style: AppText.cardTitle),
                  subtitle: const Text(
                    'f₂ mengikuti f₁ sehingga pola simpul tetap.',
                    style: AppText.caption,
                  ),
                ),
                ParameterSlider(
                  label: 'Frekuensi sumber 1',
                  symbol: 'f₁',
                  value: p.frequency1,
                  range: LabRanges.frequency,
                  unit: 'Hz',
                  spokenUnit: 'hertz',
                  onChanged: controller.setFrequency1,
                ),
                ParameterSlider(
                  label: 'Frekuensi sumber 2',
                  symbol: 'f₂',
                  value: p.secondFrequency,
                  range: LabRanges.frequency,
                  unit: 'Hz',
                  spokenUnit: 'hertz',
                  enabled: !p.linkFrequencies,
                  onChanged: controller.setFrequency2,
                ),
                ParameterSlider(
                  label: 'Amplitudo sumber 1',
                  symbol: 'A₁',
                  value: p.amplitude1,
                  range: LabRanges.amplitude,
                  unit: '%',
                  spokenUnit: 'persen',
                  onChanged: controller.setAmplitude1,
                ),
                ParameterSlider(
                  label: 'Amplitudo sumber 2',
                  symbol: 'A₂',
                  value: p.amplitude2,
                  range: LabRanges.amplitude,
                  unit: '%',
                  spokenUnit: 'persen',
                  onChanged: controller.setAmplitude2,
                ),
                ParameterSlider(
                  label: 'Fase relatif',
                  symbol: 'φ',
                  value: p.phaseDegrees,
                  range: LabRanges.relativePhase,
                  unit: '°',
                  spokenUnit: 'derajat',
                  onChanged: controller.setRelativePhase,
                ),
              ],
            ),
            gap(),
            LabSection(
              title: 'Tampilan dan pendengar',
              children: <Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.showNodalLines,
                  onChanged: controller.setShowNodalLines,
                  title: const Text('Tampilkan garis simpul', style: AppText.cardTitle),
                  subtitle: const Text(
                    '● konstruktif, ✕ destruktif (bila f₁ = f₂).',
                    style: AppText.caption,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.distanceAttenuation,
                  onChanged: controller.setDistanceAttenuation,
                  title: const Text('Peredaman jarak', style: AppText.cardTitle),
                  subtitle: const Text(
                    'Amplitudo diredam 1/√(1 + r). Bawaan mati.',
                    style: AppText.caption,
                  ),
                ),
                ParameterSlider(
                  label: 'Posisi pendengar x',
                  value: p.listener.x,
                  range: LabRanges.listenerX,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: (double v) => controller.setListener(Vec2(v, p.listener.y)),
                ),
                ParameterSlider(
                  label: 'Posisi pendengar y',
                  value: p.listener.y,
                  range: LabRanges.listenerY,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  onChanged: (double v) => controller.setListener(Vec2(p.listener.x, v)),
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
        final TwoSourcesParams p = controller.twoSources;
        final InterferenceModel model = p.model;
        return readoutSection(<Widget>[
          ReadoutCard(
            kind: ReadoutKind.configured,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Jarak sumber (d)',
                value: formatFixed(p.separation, 2),
                unit: 'm',
              ),
              ReadoutItem(label: 'Frekuensi (f₁)', value: formatInteger(p.frequency1), unit: 'Hz'),
              ReadoutItem(
                label: 'Frekuensi (f₂)',
                value: formatInteger(p.secondFrequency),
                unit: 'Hz',
              ),
              ReadoutItem(label: 'Amplitudo (A₁)', value: formatInteger(p.amplitude1), unit: '%'),
              ReadoutItem(label: 'Amplitudo (A₂)', value: formatInteger(p.amplitude2), unit: '%'),
              ReadoutItem(
                label: 'Fase relatif (φ)',
                value: formatInteger(p.phaseDegrees),
                unit: '°',
              ),
              soundSpeedItem(),
            ],
          ),
          ReadoutCard(
            kind: ReadoutKind.calculated,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Panjang gelombang (λ₁)',
                value: formatSignificant(model.wavelengthOf(model.first)),
                unit: 'm',
                formula: 'λ₁ = v / f₁',
              ),
              ReadoutItem(
                label: 'Panjang gelombang (λ₂)',
                value: formatSignificant(model.wavelengthOf(model.second)),
                unit: 'm',
                formula: 'λ₂ = v / f₂',
              ),
            ],
            footer: model.sameFrequency
                ? null
                : Text(
                    'f₁ ≠ f₂: pola berubah terhadap waktu (pelayangan).',
                    style: AppText.caption.copyWith(color: AppColors.textPrimary),
                  ),
          ),
          _ProbeCard(controller: controller),
        ]);
      },
    );
  }
}
