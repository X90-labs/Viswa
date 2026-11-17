import 'package:flutter/painting.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';
import '../../../core/format/number_format.dart';
import '../domain/lab_world.dart';
import '../physics/wave_equation.dart';
import 'paint_utils.dart';

class WavePlotLayout {
  WavePlotLayout(
    Rect bounds, {
    double leftInset = 52,
    double rightInset = 16,
    double topInset = 34,
    double bottomInset = 30,
  }) : plot = Rect.fromLTRB(
         bounds.left + leftInset,
         bounds.top + topInset,
         bounds.right - rightInset,
         bounds.bottom - bottomInset,
       );

  final Rect plot;

  double xToPx(double meters) => plot.left + meters / LabWorld.axisLength * plot.width;

  double pxToX(double px) => (px - plot.left) / plot.width * LabWorld.axisLength;

  double get centerY => plot.center.dy;

  double get amplitudePx => plot.height / 2;

  double get metersPerPixel => LabWorld.axisLength / plot.width;
}

void paintWaveBackdrop(Canvas canvas, WavePlotLayout layout) {
  final Paint grid = Paint()
    ..color = SimColors.grid
    ..strokeWidth = 1;
  final Rect plot = layout.plot;

  for (double x = 0; x <= LabWorld.axisLength + 1e-9; x += 0.5) {
    final double px = layout.xToPx(x);
    canvas.drawLine(Offset(px, plot.top), Offset(px, plot.bottom), grid);
  }
  for (final double dy in <double>[-1, -0.5, 0.5, 1]) {
    final double py = layout.centerY + dy * layout.amplitudePx;
    canvas.drawLine(Offset(plot.left, py), Offset(plot.right, py), grid);
  }

  final Path equilibrium = Path()
    ..moveTo(plot.left, layout.centerY)
    ..lineTo(plot.right, layout.centerY);
  canvas.drawPath(
    dashPath(equilibrium),
    Paint()
      ..style = PaintingStyle.stroke
      ..color = SimColors.axis
      ..strokeWidth = 1.2,
  );

  for (int m = 0; m <= LabWorld.axisLength.round(); m++) {
    final double px = layout.xToPx(m.toDouble());
    canvas.drawLine(
      Offset(px, plot.bottom),
      Offset(px, plot.bottom + 4),
      Paint()
        ..color = SimColors.axis
        ..strokeWidth = 1.2,
    );
    paintLabel(
      canvas,
      m == LabWorld.axisLength.round() ? '$m m' : '$m',
      Offset(px, plot.bottom + 6),
      alignment: Alignment.topCenter,
      backdrop: false,
    );
  }

  const double barMeters = 0.5;
  final double barLeft = plot.right - barMeters / LabWorld.axisLength * plot.width;
  final double barY = plot.top - 14;
  final Paint bar = Paint()
    ..color = SimColors.axis
    ..strokeWidth = 2;
  canvas.drawLine(Offset(barLeft, barY), Offset(plot.right, barY), bar);
  canvas.drawLine(Offset(barLeft, barY - 4), Offset(barLeft, barY + 4), bar);
  canvas.drawLine(Offset(plot.right, barY - 4), Offset(plot.right, barY + 4), bar);
  paintLabel(
    canvas,
    '${formatFixed(barMeters, 1)} m',
    Offset(barLeft - 6, barY),
    alignment: Alignment.centerRight,
    backdrop: false,
  );
}

void paintWaveCurve(Canvas canvas, WavePlotLayout layout, WaveEquation wave, double t) {
  final Rect plot = layout.plot;
  final Path path = Path();
  bool started = false;
  for (double px = plot.left; px <= plot.right + 0.01; px += 2) {
    final double x = (px - plot.left) / plot.width * LabWorld.axisLength;
    final double y = layout.centerY - wave.displacement(x, t) * layout.amplitudePx;
    if (!started) {
      path.moveTo(px, y);
      started = true;
    } else {
      path.lineTo(px, y);
    }
  }
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = SimColors.waveA,
  );
}

void paintWavelengthMarker(Canvas canvas, WavePlotLayout layout, WaveEquation wave, double t) {
  if (wave.amplitude <= 0) return;
  final double lambda = wave.wavelength;
  double first = wave.nextCrestAtOrAfter(0, t);
  if (first + lambda > LabWorld.axisLength && first - lambda >= 0) {
    first -= lambda;
  }
  final double second = first + lambda;

  final double crestY = layout.centerY - wave.amplitude * layout.amplitudePx;
  final double bracketY = (crestY - 14).clamp(layout.plot.top - 6, layout.plot.bottom);
  final double x1 = layout.xToPx(first);
  final double rawX2 = layout.xToPx(second);
  final bool overflow = rawX2 > layout.plot.right;
  final double x2 = overflow ? layout.plot.right : rawX2;

  final Paint line = Paint()
    ..color = SimColors.waveSum
    ..strokeWidth = 1.5;
  canvas.drawLine(Offset(x1, bracketY), Offset(x2, bracketY), line);
  canvas.drawLine(Offset(x1, bracketY - 5), Offset(x1, bracketY + 5), line);
  if (overflow) {
    paintArrowHead(canvas, Offset(x2, bracketY), const Offset(1, 0), 7, line);
  } else {
    canvas.drawLine(Offset(x2, bracketY - 5), Offset(x2, bracketY + 5), line);
  }

  final Path guide = Path()
    ..moveTo(x1, bracketY)
    ..lineTo(x1, crestY);
  if (!overflow) {
    guide
      ..moveTo(x2, bracketY)
      ..lineTo(x2, crestY);
  }
  canvas.drawPath(
    dashPath(guide, dash: 3, gap: 3),
    Paint()
      ..style = PaintingStyle.stroke
      ..color = SimColors.waveSum
      ..strokeWidth = 1,
  );

  paintDot(canvas, Offset(x1, crestY), 3.5, fill: SimColors.waveA);
  if (!overflow) paintDot(canvas, Offset(x2, crestY), 3.5, fill: SimColors.waveA);

  paintLabel(
    canvas,
    'λ = ${formatSignificant(lambda)} m',
    Offset((x1 + x2) / 2, bracketY - 4),
    alignment: Alignment.bottomCenter,
    style: canvasLabelBold,
  );
}

void paintSourceMarker(Canvas canvas, WavePlotLayout layout) {
  paintSpeaker(canvas, Offset(layout.plot.left - 26, layout.centerY), 26);
  paintLabel(
    canvas,
    'Sumber',
    Offset(layout.plot.left - 26, layout.centerY + 18),
    alignment: Alignment.topCenter,
    backdrop: false,
  );
}

void paintPlotFrame(Canvas canvas, Rect area) {
  canvas.drawRect(area, Paint()..color = SimColors.canvas);
  canvas.drawRect(
    area,
    Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.border
      ..strokeWidth = 1,
  );
}
