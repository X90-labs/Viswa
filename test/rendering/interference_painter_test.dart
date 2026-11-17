import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/engine/simulation_clock.dart';
import 'package:app/features/virtual_lab/physics/interference_model.dart';
import 'package:app/features/virtual_lab/physics/vec2.dart';
import 'package:app/features/virtual_lab/rendering/interference_painter.dart';
import 'package:app/features/virtual_lab/rendering/world_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_helpers.dart';

const ui.Size _size = ui.Size(500, 400);

double _timeForPeak(InterferenceModel model, Vec2 point, {required bool positive}) {
  final double r = point.distanceTo(model.first.position);
  final double k = 2 * math.pi * 440 / 343;
  final double omega = 2 * math.pi * 440;
  final double phaseTarget = positive ? math.pi / 2 : -math.pi / 2;
  double t = (k * r - phaseTarget) / omega;
  const double period = 1 / 440;
  while (t < 0) {
    t += period;
  }
  return t;
}

void main() {
  const Vec2 constructivePoint = Vec2(0, 1.2);

  testWidgets('titik konstruktif: biru saat puncak, oranye saat lembah, hampir putih saat nol', (
    WidgetTester tester,
  ) async {
    final SimulationClock clock = SimulationClock(vsync: tester);
    addTearDown(clock.dispose);
    const TwoSourcesParams params = TwoSourcesParams(
      showNodalLines: false,
      listener: Vec2(2.2, -1.8),
    );
    final InterferencePainter painter = InterferencePainter(params: params, clock: clock);
    final ui.Offset pixel = InterferencePainter.viewFor(_size).toPixel(constructivePoint);
    final InterferenceModel model = params.model;

    clock.stepPhysical(_timeForPeak(model, constructivePoint, positive: true));
    final Rgb peak = (await renderPainter(tester, painter, _size)).at(pixel);
    expect(peak.b, greaterThan(200), reason: 'puncak harus biru: $peak');
    expect(peak.r, lessThan(110), reason: 'puncak harus biru: $peak');
    expect(saturation(peak), greaterThan(150));

    clock.reset();
    clock.stepPhysical(_timeForPeak(model, constructivePoint, positive: false));
    final Rgb trough = (await renderPainter(tester, painter, _size)).at(pixel);
    expect(trough.r, greaterThan(190), reason: 'lembah harus oranye: $trough');
    expect(trough.b, lessThan(170), reason: 'lembah harus oranye: $trough');

    clock.reset();
    clock.stepPhysical(_timeForPeak(model, constructivePoint, positive: true) + 1 / 440 / 4);
    final Rgb zero = (await renderPainter(tester, painter, _size)).at(pixel);
    expect(saturation(zero), lessThan(60), reason: 'simpangan nol harus hampir putih: $zero');
  });

  testWidgets('titik destruktif tidak pernah berwarna kuat sepanjang waktu', (
    WidgetTester tester,
  ) async {
    final SimulationClock clock = SimulationClock(vsync: tester);
    addTearDown(clock.dispose);
    const TwoSourcesParams params = TwoSourcesParams(
      showNodalLines: false,
      listener: Vec2(2.2, -1.8),
    );
    final InterferenceModel model = params.model;
    final NodalCurve curve = model.nodalCurves(destructive: true, extent: 2.4).first;
    final Vec2 nodal = curve.points[curve.points.length ~/ 2 + 6];
    expect(model.steadyAmplitudeAt(nodal), closeTo(0, 1e-6));
    final ui.Offset pixel = InterferencePainter.viewFor(_size).toPixel(nodal);

    final InterferencePainter painter = InterferencePainter(params: params, clock: clock);
    for (int i = 0; i < 6; i++) {
      clock.reset();
      clock.stepPhysical(i / 6 / 440);
      final Rgb c = (await renderPainter(tester, painter, _size)).at(pixel);
      expect(saturation(c), lessThan(60), reason: 'simpul harus hampir putih pada langkah $i: $c');
    }
  });

  testWidgets('fase relatif 180° membalik titik di garis bagi menjadi destruktif', (
    WidgetTester tester,
  ) async {
    final SimulationClock clock = SimulationClock(vsync: tester);
    addTearDown(clock.dispose);
    const TwoSourcesParams params = TwoSourcesParams(
      showNodalLines: false,
      phaseDegrees: 180,
      listener: Vec2(2.2, -1.8),
    );
    final InterferencePainter painter = InterferencePainter(params: params, clock: clock);
    final ui.Offset pixel = InterferencePainter.viewFor(_size).toPixel(constructivePoint);
    for (int i = 0; i < 4; i++) {
      clock.reset();
      clock.stepPhysical(i / 4 / 440);
      final Rgb c = (await renderPainter(tester, painter, _size)).at(pixel);
      expect(saturation(c), lessThan(60), reason: 'langkah $i: $c');
    }
  });

  testWidgets('dua sumber diam: kanvas tetap putih dan tidak melempar', (
    WidgetTester tester,
  ) async {
    final SimulationClock clock = SimulationClock(vsync: tester);
    addTearDown(clock.dispose);
    const TwoSourcesParams params = TwoSourcesParams(amplitude1: 0, amplitude2: 0);
    final InterferencePainter painter = InterferencePainter(params: params, clock: clock);
    final Pixels pixels = await renderPainter(tester, painter, _size);
    final WorldView view = InterferencePainter.viewFor(_size);
    final Rgb c = pixels.at(view.toPixel(const Vec2(1.7, 1.4)));
    expect(c.r + c.g + c.b, greaterThan(3 * 245));
  });

  testWidgets('frekuensi tertinggi dan jarak sumber ekstrem dapat dilukis', (
    WidgetTester tester,
  ) async {
    final SimulationClock clock = SimulationClock(vsync: tester);
    addTearDown(clock.dispose);
    for (final TwoSourcesParams params in const <TwoSourcesParams>[
      TwoSourcesParams(frequency1: 2000, frequency2: 2000, separation: 3.0),
      TwoSourcesParams(frequency1: 100, frequency2: 100, separation: 0.2),
      TwoSourcesParams(frequency1: 440, frequency2: 1230, linkFrequencies: false, separation: 1.7),
    ]) {
      final InterferencePainter painter = InterferencePainter(params: params, clock: clock);
      clock.stepPhysical(0.00123);
      final Pixels pixels = await renderPainter(tester, painter, _size);
      expect(pixels.data.lengthInBytes, _size.width.round() * _size.height.round() * 4);
    }
  });
}
