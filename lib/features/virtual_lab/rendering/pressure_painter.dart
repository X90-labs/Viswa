import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/rendering.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';
import '../../../core/format/number_format.dart';
import '../domain/lab_params.dart';
import '../domain/lab_world.dart';
import '../engine/simulation_clock.dart';
import '../physics/pressure_model.dart';
import 'paint_utils.dart';
import 'sim_palette.dart';

class PressureLayout {
  PressureLayout(Size size) {
    final double w = size.width;
    final double h = size.height;
    const double fixed =
        captionRow + _bandGap + _bandHeight + _legendGap + _legendToGraph + _axisLabels;
    final double preferredTube = math.max(72, h * 0.27);
    final double tubeHeight = (h - fixed - minGraphHeight).clamp(minTubeHeight, preferredTube);
    tube = Rect.fromLTRB(10, captionRow, w - 10, captionRow + tubeHeight);
    inner = Rect.fromLTRB(tube.left + 26, tube.top + 8, tube.right - 8, tube.bottom - 8);
    band = Rect.fromLTRB(
      inner.left,
      tube.bottom + _bandGap,
      inner.right,
      tube.bottom + _bandGap + _bandHeight,
    );
    legendTop = band.bottom + _legendGap;
    graph = Rect.fromLTRB(
      inner.left + 30,
      legendTop + _legendToGraph,
      inner.right,
      h - _axisLabels,
    );
  }

  static const double captionRow = 26;
  static const double minGraphHeight = 56;
  static const double minTubeHeight = 52;
  static const double _bandGap = 8;
  static const double _bandHeight = 22;
  static const double _legendGap = 6;
  static const double _legendToGraph = 52;
  static const double _axisLabels = 26;

  bool get showsGraph => graph.height >= 40;

  late final Rect tube;
  late final Rect inner;
  late final Rect band;
  late final double legendTop;
  late final Rect graph;

  double xToPx(double meters) => inner.left + meters / LabWorld.tubeLength * inner.width;

  double pxToX(double px) =>
      ((px - inner.left) / inner.width * LabWorld.tubeLength).clamp(0.0, LabWorld.tubeLength);

  double get pixelsPerMeter => inner.width / LabWorld.tubeLength;
}

class PressurePainter extends CustomPainter {
  PressurePainter({required this.params, required this.clock}) : super(repaint: clock);

  static const int bins = 120;
  static const int tracerStride = 19;
  static const int tracerFirst = 9;
  static const int tracerCount = 8;

  final PressureParams params;
  final SimulationClock clock;

  late final PressureModel _model = params.model;
  late final ParticleField _field = ParticleField.lattice(length: LabWorld.tubeLength);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = SimColors.canvas);
    final PressureLayout layout = PressureLayout(size);
    final double t = clock.physicalSeconds;

    _paintTube(canvas, layout, t);
    _paintBand(canvas, layout, t);
    _paintLegend(canvas, layout);
    if (layout.showsGraph) _paintGraph(canvas, layout, t);
    _paintProbe(canvas, layout);
  }

  void _paintTube(Canvas canvas, PressureLayout layout, double t) {
    final RRect tubeShape = RRect.fromRectAndRadius(layout.tube, const Radius.circular(10));
    canvas.drawRRect(tubeShape, Paint()..color = AppColors.white);
    canvas.drawRRect(
      tubeShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.borderStrong,
    );

    final Rect inner = layout.inner;
    final int count = _field.count;
    final Float32List origins = Float32List(count * 2);
    final Float32List moving = Float32List(count * 2);
    for (int i = 0; i < count; i++) {
      final double x0 = _field.equilibriumX[i];
      final double py = inner.top + _field.rowFraction[i] * inner.height;
      origins[i * 2] = layout.xToPx(x0);
      origins[i * 2 + 1] = py;
      moving[i * 2] = layout.xToPx(x0 + _model.displacement(x0, t));
      moving[i * 2 + 1] = py;
    }
    canvas.drawRawPoints(
      PointMode.points,
      origins,
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = SimColors.axis.withValues(alpha: 0.22),
    );
    canvas.drawRawPoints(
      PointMode.points,
      moving,
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = SimColors.waveB.withValues(alpha: 0.8),
    );

    final int tracerRow = _field.rows ~/ 2;
    final double amplitudePx = _model.displacementAmplitude * layout.pixelsPerMeter;
    for (int j = 0; j < tracerCount; j++) {
      final int column = tracerFirst + tracerStride * j;
      final int i = tracerRow * _field.columns + column;
      final double ox = origins[i * 2];
      final double oy = origins[i * 2 + 1];
      canvas.drawLine(
        Offset(ox, oy - 7),
        Offset(ox, oy + 7),
        Paint()
          ..strokeWidth = 1.2
          ..color = SimColors.axis.withValues(alpha: 0.6),
      );
      if (params.showParticlePaths && amplitudePx > 0.5) {
        canvas.drawLine(
          Offset(ox - amplitudePx, oy),
          Offset(ox + amplitudePx, oy),
          Paint()
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = SimColors.waveA.withValues(alpha: 0.35),
        );
      }
      paintDot(canvas, Offset(moving[i * 2], moving[i * 2 + 1]), 4, fill: SimColors.waveA);
    }

    final double pistonShift = _model.pistonDisplacement(t) * layout.pixelsPerMeter;
    final Rect piston = Rect.fromLTWH(
      layout.tube.left + 8 + pistonShift,
      inner.top - 2,
      8,
      inner.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(piston, const Radius.circular(3)),
      Paint()..color = SimColors.boundary,
    );
    paintLabel(
      canvas,
      'Piston',
      Offset(layout.tube.left, 4),
      alignment: Alignment.topLeft,
      backdrop: false,
    );
    paintLabel(
      canvas,
      'Simpangan partikel diperbesar',
      Offset(layout.tube.right, 4),
      alignment: Alignment.topRight,
      backdrop: false,
    );
  }

  void _paintBand(Canvas canvas, PressureLayout layout, double t) {
    final Rect band = layout.band;
    final double binWidth = band.width / bins;
    for (int j = 0; j < bins; j++) {
      final double x0 = (j + 0.5) / bins * LabWorld.tubeLength;
      final double p = _model.relativePressure(x0, t);
      canvas.drawRect(
        Rect.fromLTWH(band.left + j * binWidth, band.top, binWidth + 0.6, band.height),
        Paint()..color = Color(DivergingLut.argb(p)),
      );
    }
    canvas.drawRect(
      band,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.borderStrong,
    );

    if (_model.amplitudeFraction < 0.05) return;
    final double wavelengthPx = _model.wavelength / LabWorld.tubeLength * band.width;
    final int stride = math.max(1, (20 / wavelengthPx).ceil());
    final double phase = _model.angularFrequency * t;
    final double k = _model.waveNumber;

    void glyphs(double offset, String glyph) {
      final int first = ((0 - (phase + offset)) / (2 * math.pi)).ceil();
      for (int n = first; ; n++) {
        final double x = (phase + offset + 2 * math.pi * n) / k;
        if (x > LabWorld.tubeLength) break;
        if (x < 0 || n % stride != 0) continue;
        paintLabel(
          canvas,
          glyph,
          Offset(layout.xToPx(x), band.center.dy),
          style: canvasLabelBold.copyWith(fontSize: 14),
        );
      }
    }

    glyphs(math.pi, '+');
    glyphs(0, '−');
  }

  void _paintLegend(Canvas canvas, PressureLayout layout) {
    paintLegend(canvas, Offset(layout.band.left, layout.legendTop + 26), <LegendItem>[
      LegendItem('+ Kompresi', (Canvas c, Offset o) {
        c.drawRect(
          Rect.fromCenter(center: o, width: 14, height: 14),
          Paint()..color = SimColors.compression,
        );
      }),
      LegendItem('− Rarefaksi', (Canvas c, Offset o) {
        c.drawRect(
          Rect.fromCenter(center: o, width: 14, height: 14),
          Paint()..color = SimColors.rarefaction,
        );
      }),
      LegendItem('0 Setimbang', (Canvas c, Offset o) {
        final Rect r = Rect.fromCenter(center: o, width: 14, height: 14);
        c.drawRect(r, Paint()..color = SimColors.equilibrium);
        c.drawRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = AppColors.borderStrong,
        );
      }),
    ]);
  }

  void _paintGraph(Canvas canvas, PressureLayout layout, double t) {
    final Rect graph = layout.graph;
    final Paint grid = Paint()
      ..color = SimColors.grid
      ..strokeWidth = 1;
    final double window = LabWorld.scopePeriods * _model.period;

    for (int i = 0; i <= LabWorld.scopePeriods.round(); i++) {
      final double px = graph.left + graph.width * i / LabWorld.scopePeriods;
      canvas.drawLine(Offset(px, graph.top), Offset(px, graph.bottom), grid);
      paintLabel(
        canvas,
        i == LabWorld.scopePeriods.round()
            ? '${formatSignificant(i * _model.period * 1000)} ms'
            : formatSignificant(i * _model.period * 1000),
        Offset(px, graph.bottom + 4),
        alignment: i == LabWorld.scopePeriods.round() ? Alignment.topRight : Alignment.topCenter,
        backdrop: false,
      );
    }
    canvas.drawLine(
      Offset(graph.left, graph.center.dy),
      Offset(graph.right, graph.center.dy),
      Paint()
        ..color = SimColors.axis
        ..strokeWidth = 1.2,
    );
    canvas.drawRect(
      graph,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = SimColors.grid,
    );
    paintLabel(
      canvas,
      '+100%',
      Offset(graph.left - 4, graph.top),
      alignment: Alignment.centerRight,
      backdrop: false,
    );
    paintLabel(
      canvas,
      '0',
      Offset(graph.left - 4, graph.center.dy),
      alignment: Alignment.centerRight,
      backdrop: false,
    );
    paintLabel(
      canvas,
      '−100%',
      Offset(graph.left - 4, graph.bottom),
      alignment: Alignment.centerRight,
      backdrop: false,
    );
    final double probePercent = _model.relativePressurePercent(params.probeX, t);
    final String sign = probePercent > 0.05 ? '+' : '';
    paintLabel(
      canvas,
      'Tekanan di probe: $sign${formatFixed(probePercent, 0)}%',
      Offset(graph.left, graph.top - 6),
      alignment: Alignment.bottomLeft,
      style: canvasLabelBold,
      backdrop: false,
    );

    final Path trace = Path();
    bool started = false;
    for (double px = graph.left; px <= graph.right + 0.01; px += 2) {
      final double tau = (px - graph.left) / graph.width * window;
      final double p = _model.relativePressure(params.probeX, tau);
      final double y = graph.center.dy - p * (graph.height / 2);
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

    final double tauNow = t % window;
    final double cursorX = graph.left + tauNow / window * graph.width;
    canvas.drawLine(
      Offset(cursorX, graph.top),
      Offset(cursorX, graph.bottom),
      Paint()
        ..color = SimColors.waveSum
        ..strokeWidth = 1.2,
    );
    final double pNow = _model.relativePressure(params.probeX, tauNow);
    paintDot(
      canvas,
      Offset(cursorX, graph.center.dy - pNow * (graph.height / 2)),
      4,
      fill: SimColors.waveSum,
    );
  }

  void _paintProbe(Canvas canvas, PressureLayout layout) {
    final double px = layout.xToPx(params.probeX);
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(px, layout.tube.top - 2)
          ..lineTo(px, layout.band.bottom + 2),
        dash: 5,
        gap: 3,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = SimColors.marker,
    );
    paintDiamond(canvas, Offset(px, layout.band.bottom + 2), 6, fill: SimColors.marker);
  }

  @override
  bool shouldRepaint(PressurePainter oldDelegate) =>
      oldDelegate.params != params || oldDelegate.clock != clock;
}
