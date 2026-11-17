import 'package:flutter/rendering.dart';

import '../domain/lab_params.dart';
import '../engine/simulation_clock.dart';
import '../physics/wave_equation.dart';
import 'wave_plot.dart';

class IntroWavePainter extends CustomPainter {
  IntroWavePainter({required this.params, required this.clock}) : super(repaint: clock);

  final IntroParams params;
  final SimulationClock clock;

  late final WaveEquation _wave = params.equation;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    paintPlotFrame(canvas, bounds);
    final WavePlotLayout layout = WavePlotLayout(bounds);
    final double t = clock.physicalSeconds;
    paintWaveBackdrop(canvas, layout);
    paintWaveCurve(canvas, layout, _wave, t);
    paintWavelengthMarker(canvas, layout, _wave, t);
    paintSourceMarker(canvas, layout);
  }

  @override
  bool shouldRepaint(IntroWavePainter oldDelegate) =>
      oldDelegate.params != params || oldDelegate.clock != clock;
}
