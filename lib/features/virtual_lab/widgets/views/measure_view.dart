import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/app_spacing.dart';
import '../../../../core/design/app_text.dart';
import '../../../../core/format/number_format.dart';
import '../../domain/experiment_mode.dart';
import '../../domain/lab_params.dart';
import '../../domain/lab_world.dart';
import '../../domain/measurement_result.dart';
import '../../domain/parameter_range.dart';
import '../../engine/experiment_controller.dart';
import '../../physics/wave_calculator.dart';
import '../../rendering/measure_painter.dart';
import '../canvas_frame.dart';
import '../help_panel.dart';
import '../lab_section.dart';
import '../lab_summaries.dart';
import '../mode_help.dart';
import '../mode_view.dart';
import '../parameter_slider.dart';
import '../readout_card.dart';
import 'view_helpers.dart';

class MeasureCanvas extends StatefulWidget {
  const MeasureCanvas({super.key, required this.controller});

  final ExperimentController controller;

  @override
  State<MeasureCanvas> createState() => _MeasureCanvasState();
}

class _MeasureCanvasState extends State<MeasureCanvas> {
  int? _dragIndex;
  MeasureRegion? _region;
  double? _reportedWidth;

  void _begin(Offset point, MeasureLayout layout) {
    final ExperimentController c = widget.controller;
    _region = layout.regionAt(point);
    if (_region == MeasureRegion.wave) {
      _dragIndex = c.placeRuler(layout.wave.pxToX(point.dx));
    } else {
      _dragIndex = c.placeTimeMarker(layout.fractionAt(point.dx));
    }
  }

  void _move(Offset point, MeasureLayout layout) {
    final int? index = _dragIndex;
    if (index == null) return;
    final ExperimentController c = widget.controller;
    if (_region == MeasureRegion.wave) {
      c.setRuler(index, layout.wave.pxToX(point.dx));
    } else {
      c.setTimeMarker(index, layout.fractionAt(point.dx));
    }
  }

  void _end() {
    _dragIndex = null;
    _region = null;
  }

  @override
  Widget build(BuildContext context) {
    final ExperimentController c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (BuildContext context, Widget? child) {
        return CanvasFrame(
          controller: c,
          summary: describeMeasure(c.measure, c.currentObservation, running: c.isRunning),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final MeasureLayout layout = MeasureLayout(constraints.biggest);
              if (_reportedWidth != layout.plotWidth) {
                _reportedWidth = layout.plotWidth;
                WidgetsBinding.instance.addPostFrameCallback((Duration _) {
                  if (mounted) c.reportPlotWidth(layout.plotWidth);
                });
              }
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (DragDownDetails d) => _begin(d.localPosition, layout),
                onPanUpdate: (DragUpdateDetails d) => _move(d.localPosition, layout),
                onPanEnd: (DragEndDetails d) => _end(),
                onPanCancel: _end,
                child: GuardedCanvas(
                  repaint: c.clock,
                  painter: MeasurePainter(state: c.measure, clock: c.clock),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class MeasureView extends ModeView {
  const MeasureView();

  @override
  ExperimentMode get mode => ExperimentMode.measure;

  @override
  double get canvasAspectRatio => 1.3;

  @override
  HelpContent get help => ModeHelp.measure;

  @override
  Widget buildCanvas(BuildContext context, ExperimentController controller) =>
      MeasureCanvas(controller: controller);

  @override
  Widget buildControls(BuildContext context, ExperimentController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? child) {
        final MeasureState m = controller.measure;
        final double windowMs = LabWorld.scopePeriods * WaveCalculator.period(m.frequency) * 1000;
        final ParameterRange timeRange = ParameterRange(
          min: 0,
          max: windowMs,
          step: windowMs / 200,
          defaultValue: 0,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LabSection(
              title: 'Parameter',
              onHelp: () => showHelpPanel(context, help),
              children: <Widget>[
                ParameterSlider(
                  label: 'Frekuensi',
                  symbol: 'f',
                  value: m.frequency,
                  range: LabRanges.frequency,
                  unit: 'Hz',
                  spokenUnit: 'hertz',
                  onChanged: controller.setMeasureFrequency,
                ),
              ],
            ),
            gap(),
            LabSection(
              title: 'Penanda ukur',
              children: <Widget>[
                ParameterSlider(
                  label: 'Penanda jarak x₁',
                  value: m.rulerA,
                  range: LabRanges.rulerPosition,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  unsetText: 'belum diatur',
                  onChanged: (double v) => controller.setRuler(0, v),
                ),
                ParameterSlider(
                  label: 'Penanda jarak x₂',
                  value: m.rulerB,
                  range: LabRanges.rulerPosition,
                  unit: 'm',
                  spokenUnit: 'meter',
                  decimals: 2,
                  unsetText: 'belum diatur',
                  onChanged: (double v) => controller.setRuler(1, v),
                ),
                ParameterSlider(
                  label: 'Penanda waktu t₁',
                  value: m.timeA == null ? null : m.timeA! * windowMs,
                  range: timeRange,
                  unit: 'ms',
                  spokenUnit: 'milidetik',
                  decimals: 2,
                  unsetText: 'belum diatur',
                  onChanged: (double v) => controller.setTimeMarker(0, v / windowMs),
                ),
                ParameterSlider(
                  label: 'Penanda waktu t₂',
                  value: m.timeB == null ? null : m.timeB! * windowMs,
                  range: timeRange,
                  unit: 'ms',
                  spokenUnit: 'milidetik',
                  decimals: 2,
                  unsetText: 'belum diatur',
                  onChanged: (double v) => controller.setTimeMarker(1, v / windowMs),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: m.snapToCrest,
                  onChanged: controller.setSnapToCrest,
                  title: const Text('Tempel ke puncak', style: AppText.cardTitle),
                  subtitle: const Text(
                    'Penanda otomatis tepat di puncak. Jeda simulasi saat menempatkan penanda jarak.',
                    style: AppText.caption,
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: controller.currentObservation.isEmpty
                          ? null
                          : controller.recordMeasurement,
                      icon: const Icon(Icons.bookmark_add_rounded),
                      label: const Text('Tandai'),
                    ),
                    OutlinedButton.icon(
                      onPressed: m.hasMarkers || m.records.isNotEmpty
                          ? controller.clearMeasurements
                          : null,
                      icon: const Icon(Icons.delete_sweep_rounded),
                      label: const Text('Hapus pengukuran'),
                    ),
                  ],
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
        final MeasureState m = controller.measure;
        final MeasurementResult obs = controller.currentObservation;
        final double period = WaveCalculator.period(m.frequency);
        final double lambda = WaveCalculator.wavelength(frequency: m.frequency);

        final List<ReadoutItem> observed = <ReadoutItem>[
          if (obs.wavelength != null)
            ReadoutItem(
              label: 'Panjang gelombang teramati (λ_obs)',
              value: formatSignificant(obs.wavelength!),
              unit: 'm',
              uncertainty: formatSignificant(obs.wavelengthUncertainty!, digits: 2),
              formula: 'λ_obs = |x₂ − x₁|',
            ),
          if (obs.period != null) ...<ReadoutItem>[
            ReadoutItem(
              label: 'Periode teramati (T_obs)',
              value: milliseconds(obs.period!),
              unit: 'ms',
              uncertainty: formatSignificant(obs.periodUncertainty! * 1000, digits: 2),
              formula: 'T_obs = |t₂ − t₁|',
            ),
            ReadoutItem(
              label: 'Frekuensi teramati (f_obs)',
              value: formatSignificant(obs.frequency!),
              unit: 'Hz',
              uncertainty: formatSignificant(obs.frequencyUncertainty!, digits: 2),
              formula: 'f_obs = 1 / T_obs',
            ),
          ],
          if (obs.speed != null) ...<ReadoutItem>[
            ReadoutItem(
              label: 'Cepat rambat teramati (v_obs)',
              value: formatSignificant(obs.speed!),
              unit: 'm/s',
              uncertainty: formatSignificant(obs.speedUncertainty!, digits: 2),
              formula: 'v_obs = λ_obs / T_obs',
            ),
            ReadoutItem(
              label: 'Deviasi terhadap nilai dihitung',
              value:
                  '${obs.speedDeviationPercent! >= 0 ? '+' : ''}${formatFixed(obs.speedDeviationPercent!, 1)}',
              unit: '%',
            ),
          ],
        ];

        return readoutSection(<Widget>[
          ReadoutCard(
            kind: ReadoutKind.configured,
            items: <ReadoutItem>[
              ReadoutItem(label: 'Frekuensi (f)', value: formatInteger(m.frequency), unit: 'Hz'),
              soundSpeedItem(),
            ],
          ),
          ReadoutCard(
            kind: ReadoutKind.calculated,
            items: <ReadoutItem>[
              ReadoutItem(
                label: 'Periode (T)',
                value: milliseconds(period),
                unit: 'ms',
                formula: 'T = 1 / f',
              ),
              ReadoutItem(
                label: 'Panjang gelombang (λ)',
                value: formatSignificant(lambda),
                unit: 'm',
                formula: 'λ = v / f',
              ),
              ReadoutItem(
                label: 'Cepat rambat (v)',
                value: formatSignificant(m.frequency * lambda),
                unit: 'm/s',
                formula: 'v = f · λ',
              ),
            ],
          ),
          ReadoutCard(
            kind: ReadoutKind.observed,
            items: observed,
            emptyHint: 'Seret di kanvas atau gunakan slider penanda untuk mulai mengukur.',
            footer: m.records.isEmpty ? null : _Records(records: m.records),
          ),
        ]);
      },
    );
  }
}

class _Records extends StatelessWidget {
  const _Records({required this.records});

  final List<MeasurementResult> records;

  String _row(int index, MeasurementResult r) {
    final List<String> parts = <String>['f = ${formatInteger(r.configuredFrequency)} Hz'];
    if (r.wavelength != null) parts.add('λ = ${formatSignificant(r.wavelength!)} m');
    if (r.period != null) parts.add('T = ${milliseconds(r.period!)} ms');
    if (r.speed != null) {
      parts.add('v = ${formatSignificant(r.speed!)} m/s');
      parts.add(
        '${r.speedDeviationPercent! >= 0 ? '+' : ''}${formatFixed(r.speedDeviationPercent!, 1)}%',
      );
    }
    return '${index + 1}. ${parts.join(' · ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Pengukuran tercatat, ${records.length} catatan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Divider(color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),
          const Text('Pengukuran tercatat', style: AppText.cardTitle),
          const SizedBox(height: AppSpacing.xs),
          for (int i = 0; i < records.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                _row(i, records[i]),
                style: AppText.caption.copyWith(color: AppColors.textPrimary),
              ),
            ),
        ],
      ),
    );
  }
}
