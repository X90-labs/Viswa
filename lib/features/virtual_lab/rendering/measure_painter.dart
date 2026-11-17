import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';
import '../../../core/format/number_format.dart';
import '../domain/lab_params.dart';
import '../domain/lab_world.dart';
import '../engine/simulation_clock.dart';
import '../physics/wave_equation.dart';
import 'paint_utils.dart';
import 'wave_plot.dart';

enum MeasureRegion { wave, scope }

class MeasureLayout {
  MeasureLayout(this.size)
    : waveBounds = Rect.fromLTWH(0, 0, size.width, size.height * 0.58),
      scopeBounds = Rect.fromLTWH(0, size.height * 0.58, size.width, size.height * 0.42) {
    wave = WavePlotLayout(waveBounds, bottomInset: 28);
    scopePlot = Rect.fromLTRB(
      wave.plot.left,
      scopeBounds.top + 26,
      wave.plot.right,
      scopeBounds.bottom - 26,
    );
  }

  final Size size;
  final Rect waveBounds;
  final Rect scopeBounds;
  late final WavePlotLayout wave;
  late final Rect scopePlot;

  double get plotWidth => wave.plot.width;

  MeasureRegion regionAt(Offset point) =>
      point.dy < waveBounds.bottom ? MeasureRegion.wave : MeasureRegion.scope;

  double fractionAt(double px) => ((px - scopePlot.left) / scopePlot.width).clamp(0.0, 1.0);

  double fractionToPx(double fraction) => scopePlot.left + fraction * scopePlot.width;
}

class MeasurePainter extends CustomPainter {
  MeasurePainter({required this.state, required this.clock}) : super(repaint: clock);

  final MeasureState state;
  final SimulationClock clock;

  late final WaveEquation _wave = state.equation;

  @override
  void paint(Canvas canvas, Size size) {
    final MeasureLayout layout = MeasureLayout(size);
    paintPlotFrame(canvas, Offset.zero & size);
    final double t = clock.physicalSeconds;

    paintWaveBackdrop(canvas, layout.wave);
    paintWaveCurve(canvas, layout.wave, _wave, t);
    paintSourceMarker(canvas, layout.wave);
    _paintObservationPoint(canvas, layout, t);
    _paintRulerMarkers(canvas, layout);

    canvas.drawLine(
      Offset(0, layout.scopeBounds.top),
      Offset(size.width, layout.scopeBounds.top),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1,
    );
    _paintScope(canvas, layout, t);
  }

  void _paintObservationPoint(Canvas canvas, MeasureLayout layout, double t) {
    final double px = layout.wave.xToPx(LabWorld.observationX);
    final Rect plot = layout.wave.plot;
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(px, plot.top)
          ..lineTo(px, plot.bottom),
        dash: 3,
        gap: 3,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = SimColors.axis
        ..strokeWidth = 1,
    );
    final double y =
        layout.wave.centerY -
        _wave.displacement(LabWorld.observationX, t) * layout.wave.amplitudePx;
    paintDot(canvas, Offset(px, y), 4, fill: SimColors.waveSum);
    paintLabel(
      canvas,
      'titik pengamatan',
      Offset(px + 6, plot.top + 2),
      alignment: Alignment.topLeft,
    );
  }

  void _paintRulerMarkers(Canvas canvas, MeasureLayout layout) {
    final Rect plot = layout.wave.plot;
    final double? a = state.rulerA;
    final double? b = state.rulerB;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = SimColors.marker
      ..strokeWidth = 1.5;

    void marker(double meters, String label) {
      final double px = layout.wave.xToPx(meters);
      canvas.drawPath(
        dashPath(
          Path()
            ..moveTo(px, plot.top)
            ..lineTo(px, plot.bottom),
          dash: 5,
          gap: 3,
        ),
        stroke,
      );
      paintDiamond(canvas, Offset(px, layout.wave.centerY), 7, fill: SimColors.marker);
      paintLabel(
        canvas,
        label,
        Offset(px, plot.bottom - 6),
        alignment: Alignment.bottomCenter,
        style: canvasLabelBold,
      );
    }

    if (a != null) marker(a, 'x₁');
    if (b != null) marker(b, 'x₂');
    if (a != null && b != null) {
      final double ax = layout.wave.xToPx(a);
      final double bx = layout.wave.xToPx(b);
      final double y = plot.top + 18;
      final Paint arrow = Paint()
        ..color = SimColors.marker
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(ax, y), Offset(bx, y), arrow);
      final double direction = bx >= ax ? 1 : -1;
      paintArrowHead(canvas, Offset(bx, y), Offset(direction, 0), 6, arrow);
      paintArrowHead(canvas, Offset(ax, y), Offset(-direction, 0), 6, arrow);
      paintLabel(
        canvas,
        '|x₂ − x₁| = ${formatSignificant((b - a).abs())} m',
        Offset((ax + bx) / 2, y - 3),
        alignment: Alignment.bottomCenter,
        style: canvasLabelBold,
      );
    }
  }

  void _paintScope(Canvas canvas, MeasureLayout layout, double t) {
    final Rect plot = layout.scopePlot;
    final double period = _wave.period;
    final double window = LabWorld.scopePeriods * period;
    final Paint grid = Paint()
      ..color = SimColors.grid
      ..strokeWidth = 1;

    for (int i = 0; i <= LabWorld.scopePeriods.round(); i++) {
      final double px = layout.fractionToPx(i / LabWorld.scopePeriods);
      canvas.drawLine(Offset(px, plot.top), Offset(px, plot.bottom), grid);
      paintLabel(
        canvas,
        i == LabWorld.scopePeriods.round()
            ? '${formatSignificant(i * period * 1000)} ms'
            : formatSignificant(i * period * 1000),
        Offset(px, plot.bottom + 5),
        alignment: i == LabWorld.scopePeriods.round() ? Alignment.topRight : Alignment.topCenter,
        backdrop: false,
      );
    }
    canvas.drawLine(
      Offset(plot.left, plot.center.dy),
      Offset(plot.right, plot.center.dy),
      Paint()
        ..color = SimColors.axis
        ..strokeWidth = 1.2,
    );
    canvas.drawRect(
      plot,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = SimColors.grid
        ..strokeWidth = 1,
    );

    final Path trace = Path();
    bool started = false;
    for (double px = plot.left; px <= plot.right + 0.01; px += 2) {
      final double tau = (px - plot.left) / plot.width * window;
      final double normalized = _wave.displacement(LabWorld.observationX, tau) / _wave.amplitude;
      final double y = plot.center.dy - normalized * (plot.height / 2);
      if (!started) {
        trace.moveTo(px, y);
        started = true;
      } else {
        trace.lineTo(px, y);
      }
    }
    canvas.drawPath(
      trace,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = SimColors.waveA,
    );

    paintLabel(
      canvas,
      'y di x = ${formatFixed(LabWorld.observationX, 1)} m terhadap waktu',
      Offset(plot.left, plot.top - 6),
      alignment: Alignment.bottomLeft,
      backdrop: false,
    );

    final double tauNow = t % window;
    final double cursorX = plot.left + tauNow / window * plot.width;
    canvas.drawLine(
      Offset(cursorX, plot.top),
      Offset(cursorX, plot.bottom),
      Paint()
        ..color = SimColors.waveSum
        ..strokeWidth = 1.2,
    );
    final double cursorY =
        plot.center.dy -
        _wave.displacement(LabWorld.observationX, tauNow) / _wave.amplitude * (plot.height / 2);
    paintDot(canvas, Offset(cursorX, cursorY), 4, fill: SimColors.waveSum);

    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = SimColors.marker
      ..strokeWidth = 1.5;
    void marker(double fraction, String label) {
      final double px = layout.fractionToPx(fraction);
      canvas.drawPath(
        dashPath(
          Path()
            ..moveTo(px, plot.top)
            ..lineTo(px, plot.bottom),
          dash: 5,
          gap: 3,
        ),
        stroke,
      );
      paintDiamond(canvas, Offset(px, plot.top), 6, fill: SimColors.marker);
      paintLabel(
        canvas,
        label,
        Offset(px, plot.bottom - 4),
        alignment: Alignment.bottomCenter,
        style: canvasLabelBold,
      );
    }

    final double? a = state.timeA;
    final double? b = state.timeB;
    if (a != null) marker(a, 't₁');
    if (b != null) marker(b, 't₂');
    if (a != null && b != null) {
      final double ax = layout.fractionToPx(a);
      final double bx = layout.fractionToPx(b);
      final double y = plot.center.dy + math.min(plot.height / 2 - 12, 22);
      final Paint arrow = Paint()
        ..color = SimColors.marker
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(ax, y), Offset(bx, y), arrow);
      final double direction = bx >= ax ? 1 : -1;
      paintArrowHead(canvas, Offset(bx, y), Offset(direction, 0), 6, arrow);
      paintArrowHead(canvas, Offset(ax, y), Offset(-direction, 0), 6, arrow);
    }
  }

  @override
  bool shouldRepaint(MeasurePainter oldDelegate) =>
      oldDelegate.state != state || oldDelegate.clock != clock;
}
