import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/domain/lab_world.dart';
import 'package:app/features/virtual_lab/engine/simulation_clock.dart';
import 'package:app/features/virtual_lab/physics/pressure_model.dart';
import 'package:app/features/virtual_lab/physics/vec2.dart';
import 'package:app/features/virtual_lab/rendering/intro_painter.dart';
import 'package:app/features/virtual_lab/rendering/measure_painter.dart';
import 'package:app/features/virtual_lab/rendering/pressure_painter.dart';
import 'package:app/features/virtual_lab/rendering/reflection_painter.dart';
import 'package:app/features/virtual_lab/rendering/wave_plot.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_helpers.dart';

const ui.Size _wide = ui.Size(480, 300);
const ui.Size _square = ui.Size(480, 420);

bool _waveBlue(Rgb c) => c.b > 220 && c.r < 80 && c.g > 120 && c.g < 180;

void main() {
  group('Intro', () {
    testWidgets('tinggi gelombang mengikuti amplitudo', (WidgetTester tester) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      final WavePlotLayout layout = WavePlotLayout(ui.Offset.zero & _wide);
      final ui.Rect search = ui.Rect.fromLTRB(
        layout.plot.left + 4,
        layout.plot.top - 2,
        layout.plot.right,
        layout.centerY,
      );

      Future<double> reach(double amplitude) async {
        final IntroWavePainter painter = IntroWavePainter(
          params: IntroParams(amplitude: amplitude),
          clock: clock,
        );
        final Pixels pixels = await renderPainter(tester, painter, _wide);
        final int? top = pixels.topmost(search, _waveBlue);
        return top == null ? 0 : (layout.centerY - top) / layout.amplitudePx;
      }

      final double full = await reach(100);
      final double half = await reach(50);
      final double quarter = await reach(25);
      expect(full, closeTo(1.0, 0.1));
      expect(half, closeTo(0.5, 0.1));
      expect(quarter, closeTo(0.25, 0.1));
      expect(await reach(0), lessThan(0.03));
    });

    testWidgets('frekuensi dua kali lipat menggandakan jumlah osilasi sepanjang sumbu', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      final WavePlotLayout layout = WavePlotLayout(ui.Offset.zero & _wide);

      Future<int> crossings(double frequency) async {
        final IntroWavePainter painter = IntroWavePainter(
          params: IntroParams(frequency: frequency, amplitude: 100),
          clock: clock,
        );
        final Pixels pixels = await renderPainter(tester, painter, _wide);
        int count = 0;
        bool inside = false;
        final int y = layout.centerY.round();
        for (int x = layout.plot.left.round() + 6; x < layout.plot.right.round(); x++) {
          final bool hit =
              _waveBlue(pixels.at(ui.Offset(x.toDouble(), y.toDouble()))) ||
              _waveBlue(pixels.at(ui.Offset(x.toDouble(), y - 1.0))) ||
              _waveBlue(pixels.at(ui.Offset(x.toDouble(), y + 1.0)));
          if (hit && !inside) count++;
          inside = hit;
        }
        return count;
      }

      final int low = await crossings(300);
      final int high = await crossings(600);
      expect(low, inInclusiveRange(6, 8));
      expect(high, inInclusiveRange(13, 15));
      expect(high / low, closeTo(2, 0.35));
    });

    testWidgets('gelombang merambat: bentuk berubah seiring waktu fisik', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      final IntroWavePainter painter = IntroWavePainter(params: const IntroParams(), clock: clock);
      final Pixels before = await renderPainter(tester, painter, _wide);
      clock.stepPhysical(1 / 440 / 4);
      final Pixels after = await renderPainter(tester, painter, _wide);
      final WavePlotLayout layout = WavePlotLayout(ui.Offset.zero & _wide);
      final ui.Rect plot = layout.plot;
      final int a = before.count(plot, _waveBlue);
      int differing = 0;
      for (int x = plot.left.round() + 4; x < plot.right.round(); x += 3) {
        for (int y = plot.top.round(); y < plot.bottom.round(); y += 3) {
          if (_waveBlue(before.at(ui.Offset(x.toDouble(), y.toDouble()))) !=
              _waveBlue(after.at(ui.Offset(x.toDouble(), y.toDouble())))) {
            differing++;
          }
        }
      }
      expect(a, greaterThan(100));
      expect(differing, greaterThan(40));
    });
  });

  group('Measure', () {
    testWidgets(
      'penanda pengguna tergambar dan tata letak membedakan area gelombang dan osiloskop',
      (WidgetTester tester) async {
        final SimulationClock clock = SimulationClock(vsync: tester);
        addTearDown(clock.dispose);
        const ui.Size size = ui.Size(480, 340);
        final MeasureLayout layout = MeasureLayout(size);
        expect(layout.regionAt(const ui.Offset(100, 20)), MeasureRegion.wave);
        expect(layout.regionAt(const ui.Offset(100, 300)), MeasureRegion.scope);
        expect(layout.fractionAt(layout.scopePlot.left - 50), 0);
        expect(layout.fractionAt(layout.scopePlot.right + 50), 1);
        expect(layout.fractionToPx(0.5), closeTo(layout.scopePlot.center.dx, 1e-9));

        final Pixels none = await renderPainter(
          tester,
          MeasurePainter(state: const MeasureState(), clock: clock),
          size,
        );
        final Pixels marked = await renderPainter(
          tester,
          MeasurePainter(
            state: const MeasureState(rulerA: 0.5, rulerB: 1.4, timeA: 0.2, timeB: 0.55),
            clock: clock,
          ),
          size,
        );
        bool isMarker(Rgb c) => c.r > 170 && c.g < 90 && c.b < 90;
        expect(none.count(ui.Offset.zero & size, isMarker), 0);
        expect(marked.count(ui.Offset.zero & size, isMarker), greaterThan(150));
        final double markerX = layout.wave.xToPx(0.5);
        expect(
          marked.count(
            ui.Rect.fromLTWH(markerX - 3, layout.wave.plot.top, 6, layout.wave.plot.height),
            isMarker,
          ),
          greaterThan(10),
        );
      },
    );

    testWidgets('jejak osiloskop di titik pengamatan sesuai model pada banyak frekuensi', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      const ui.Size size = ui.Size(480, 340);
      final MeasureLayout layout = MeasureLayout(size);
      for (final double f in <double>[100, 440, 2000]) {
        final MeasureState state = MeasureState(frequency: f);
        final Pixels pixels = await renderPainter(
          tester,
          MeasurePainter(state: state, clock: clock),
          size,
        );
        final int top = pixels.topmost(layout.scopePlot.deflate(1), _waveBlue)!;
        expect(
          top,
          closeTo(layout.scopePlot.top, 4),
          reason: 'puncak jejak harus mencapai batas atas pada f=$f',
        );
      }
    });
  });

  group('Reflection', () {
    const ReflectionParams vertical = ReflectionParams(
      frequency: 600,
      wallDistance: 2.0,
      receiver: Vec2(0.0, 1.5),
    );

    testWidgets('gelombang datang tidak menembus dinding sedangkan di depannya ada', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      clock.stepPhysical(0.012);
      final ReflectionPainter painter = ReflectionPainter(
        params: vertical,
        pulses: const <double>[],
        clock: clock,
      );
      final Pixels pixels = await renderPainter(tester, painter, _square);
      final view = ReflectionPainter.viewFor(_square);
      final ui.Rect behind = ui.Rect.fromPoints(
        view.toPixel(const Vec2(2.15, 1.0)),
        view.toPixel(const Vec2(3.85, -1.0)),
      );
      final ui.Rect front = ui.Rect.fromPoints(
        view.toPixel(const Vec2(0.3, 0.6)),
        view.toPixel(const Vec2(1.85, -0.6)),
      );
      expect(pixels.count(behind, isBlue), 0, reason: 'tidak boleh ada gelombang di balik dinding');
      expect(pixels.count(front, isBlue), greaterThan(30));
    });

    testWidgets('koefisien pantul 0 menghilangkan gelombang pantul', (WidgetTester tester) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      clock.stepPhysical(0.012);
      final view = ReflectionPainter.viewFor(_square);
      final ui.Rect region = ui.Rect.fromPoints(
        view.toPixel(const Vec2(0.4, -0.2)),
        view.toPixel(const Vec2(1.8, -1.8)),
      );

      Future<int> deepCount(double coefficient) async {
        final ReflectionPainter painter = ReflectionPainter(
          params: vertical.copyWith(reflectionCoefficient: coefficient),
          pulses: const <double>[],
          clock: clock,
        );
        final Pixels pixels = await renderPainter(tester, painter, _square);
        return pixels.count(region, (Rgb c) => c.b > 130 && c.r < 60 && c.g < 110);
      }

      expect(await deepCount(0), 0);
      expect(await deepCount(100), greaterThan(10));
    });

    testWidgets('mode pulsa: tanpa pulsa tidak ada cincin, setelah dikirim muncul di radius v·Δt', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      const ReflectionParams pulse = ReflectionParams(
        wallDistance: 2.5,
        mode: ReflectionWaveMode.pulse,
        receiver: Vec2(0.0, 1.5),
      );
      final view = ReflectionPainter.viewFor(_square);
      final ui.Rect rim = ui.Rect.fromCenter(
        center: view.toPixel(const Vec2(1.0, -0.15)),
        width: 14,
        height: 4,
      );
      final ui.Rect elsewhere = ui.Rect.fromCenter(
        center: view.toPixel(const Vec2(0.55, -0.15)),
        width: 14,
        height: 4,
      );

      clock.stepPhysical(1.0 / 343 * 1.2);
      final Pixels without = await renderPainter(
        tester,
        ReflectionPainter(params: pulse, pulses: const <double>[], clock: clock),
        _square,
      );
      expect(without.count(rim, isBlue), 0);

      final Pixels withPulse = await renderPainter(
        tester,
        ReflectionPainter(params: pulse, pulses: const <double>[1.0 / 343 * 0.2], clock: clock),
        _square,
      );
      expect(withPulse.count(rim, isBlue), greaterThan(8));
      expect(withPulse.count(elsewhere, isBlue), 0);
    });

    testWidgets('semua orientasi dinding dan mode dapat dilukis, termasuk tanpa jalur spekular', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      clock.stepPhysical(0.01);
      for (final double angle in <double>[-45, -10, 0, 25, 45]) {
        for (final ReflectionWaveMode mode in ReflectionWaveMode.values) {
          final ReflectionParams params = ReflectionParams(
            wallAngleDegrees: angle,
            wallDistance: 0.5,
            mode: mode,
            frequency: 2000,
            receiver: Vec2(0.1, angle < 0 ? -1.9 : 1.9),
          );
          final Pixels pixels = await renderPainter(
            tester,
            ReflectionPainter(params: params, pulses: const <double>[0.001, 0.0095], clock: clock),
            _square,
          );
          expect(pixels.data.lengthInBytes, _square.width.round() * _square.height.round() * 4);
        }
      }
    });
  });

  group('Air Pressure', () {
    testWidgets('pita tekanan biru di kompresi dan oranye di rarefaksi pada posisi hasil model', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      const PressureParams params = PressureParams(frequency: 300, amplitude: 100);
      final PressureModel model = params.model;
      final PressureLayout layout = PressureLayout(_square);
      clock.stepPhysical(0.0009);
      final double t = clock.physicalSeconds;
      final Pixels pixels = await renderPainter(
        tester,
        PressurePainter(params: params, clock: clock),
        _square,
      );

      final double compressionX =
          ((model.angularFrequency * t + math.pi) % (2 * math.pi)) / model.waveNumber;
      final double rarefactionX = ((model.angularFrequency * t) % (2 * math.pi)) / model.waveNumber;
      expect(model.relativePressure(compressionX, t), closeTo(1, 1e-9));
      expect(model.relativePressure(rarefactionX, t), closeTo(-1, 1e-9));

      final double y = layout.band.bottom - 3;
      final Rgb compression = pixels.at(ui.Offset(layout.xToPx(compressionX) - 12, y));
      final Rgb rarefaction = pixels.at(ui.Offset(layout.xToPx(rarefactionX) - 12, y));
      expect(isBlue(compression), isTrue, reason: 'kompresi: $compression');
      expect(isOrange(rarefaction), isTrue, reason: 'rarefaksi: $rarefaction');
    });

    testWidgets('amplitudo nol: pita putih dan partikel diam di setimbang', (
      WidgetTester tester,
    ) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      const PressureParams params = PressureParams(amplitude: 0);
      final PressureLayout layout = PressureLayout(_square);
      final PressurePainter painter = PressurePainter(params: params, clock: clock);
      clock.stepPhysical(0.001);
      final Pixels first = await renderPainter(tester, painter, _square);
      clock.stepPhysical(0.0007);
      final Pixels second = await renderPainter(tester, painter, _square);
      final ui.Rect band = layout.band.deflate(2);
      final double probe = layout.xToPx(params.probeX);
      final ui.Rect left = ui.Rect.fromLTRB(band.left, band.top, probe - 10, band.bottom);
      final ui.Rect right = ui.Rect.fromLTRB(probe + 10, band.top, band.right, band.bottom);
      for (final Pixels frame in <Pixels>[first, second]) {
        expect(frame.count(left, (Rgb c) => saturation(c) > 25), 0);
        expect(frame.count(right, (Rgb c) => saturation(c) > 25), 0);
      }
      final ui.Rect tube = layout.inner;
      for (int x = tube.left.round(); x < tube.right.round(); x += 5) {
        for (int y = tube.top.round(); y < tube.bottom.round(); y += 5) {
          final ui.Offset p = ui.Offset(x.toDouble(), y.toDouble());
          expect(first.at(p), second.at(p));
        }
      }
    });

    testWidgets('semua frekuensi dan amplitudo ekstrem dapat dilukis', (WidgetTester tester) async {
      final SimulationClock clock = SimulationClock(vsync: tester);
      addTearDown(clock.dispose);
      clock.stepPhysical(0.00031);
      for (final PressureParams params in const <PressureParams>[
        PressureParams(frequency: 100, amplitude: 100, showParticlePaths: true),
        PressureParams(frequency: 2000, amplitude: 100, showParticlePaths: true, probeX: 4),
        PressureParams(frequency: 440, amplitude: 3, probeX: 0),
      ]) {
        final Pixels pixels = await renderPainter(
          tester,
          PressurePainter(params: params, clock: clock),
          _square,
        );
        expect(pixels.data.lengthInBytes, _square.width.round() * _square.height.round() * 4);
      }
      expect(LabWorld.tubeLength, 4.0);
    });
  });
}
