import 'dart:math' as math;

import 'package:app/features/virtual_lab/domain/lab_params.dart';
import 'package:app/features/virtual_lab/domain/measurement_result.dart';
import 'package:app/features/virtual_lab/physics/measurement_model.dart';
import 'package:app/features/virtual_lab/physics/wave_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

MeasurementResult _evaluate({
  double frequency = 440,
  double? rulerA,
  double? rulerB,
  double? timeA,
  double? timeB,
  double metersPerPixel = 0.0125,
  double secondsPerPixel = 4e-6,
}) => MeasurementModel.evaluate(
  frequency: frequency,
  rulerA: rulerA,
  rulerB: rulerB,
  timeA: timeA,
  timeB: timeB,
  metersPerPixel: metersPerPixel,
  secondsPerPixel: secondsPerPixel,
);

void main() {
  group('panjang gelombang teramati', () {
    test('λ_obs = jarak antar dua penanda dengan ketidakpastian = resolusi piksel', () {
      final Observation observed = MeasurementModel.wavelength(
        markerA: 0.4,
        markerB: 1.2,
        metersPerPixel: 0.0125,
      )!;
      expect(observed.value, closeTo(0.8, 1e-12));
      expect(observed.uncertainty, 0.0125);
    });

    test('urutan penanda tidak memengaruhi hasil', () {
      final Observation ab = MeasurementModel.wavelength(
        markerA: 0.4,
        markerB: 1.2,
        metersPerPixel: 0.01,
      )!;
      final Observation ba = MeasurementModel.wavelength(
        markerA: 1.2,
        markerB: 0.4,
        metersPerPixel: 0.01,
      )!;
      expect(ab.value, ba.value);
    });

    test('tidak ada nilai bila penanda belum lengkap atau berimpit', () {
      expect(MeasurementModel.wavelength(markerA: null, markerB: 1, metersPerPixel: 0.01), isNull);
      expect(MeasurementModel.wavelength(markerA: 1, markerB: null, metersPerPixel: 0.01), isNull);
      expect(MeasurementModel.wavelength(markerA: 1, markerB: 1, metersPerPixel: 0.01), isNull);
    });
  });

  group('periode teramati', () {
    test('T_obs = selisih fraksi jendela × durasi jendela (3T)', () {
      final double window = 3 * WaveCalculator.period(440);
      final Observation observed = MeasurementModel.period(
        fractionA: 0.2,
        fractionB: 0.5,
        windowSeconds: window,
        secondsPerPixel: 4e-6,
      )!;
      expect(observed.value, closeTo(0.3 * window, 1e-15));
    });

    test('tidak ada nilai bila penanda waktu belum lengkap', () {
      expect(
        MeasurementModel.period(
          fractionA: 0.1,
          fractionB: null,
          windowSeconds: 0.01,
          secondsPerPixel: 1e-6,
        ),
        isNull,
      );
    });
  });

  group('evaluate', () {
    final double lambda = 343 / 440;

    test('satu panjang gelombang dan satu periode tepat menghasilkan v = 343 m/s', () {
      final MeasurementResult result = _evaluate(
        rulerA: 0.5,
        rulerB: 0.5 + lambda,
        timeA: 0.1,
        timeB: 0.1 + 1 / 3,
      );
      expect(result.wavelength, closeTo(lambda, 1e-9));
      expect(result.period, closeTo(1 / 440, 1e-12));
      expect(result.frequency, closeTo(440, 1e-6));
      expect(result.speed, closeTo(343, 1e-6));
      expect(result.speedDeviationPercent, closeTo(0, 1e-6));
    });

    test('deviasi persen mengikuti kesalahan penanda pengguna', () {
      final MeasurementResult result = _evaluate(
        rulerA: 0.5,
        rulerB: 0.5 + lambda * 1.05,
        timeA: 0,
        timeB: 1 / 3,
      );
      expect(result.speedDeviationPercent, closeTo(5, 1e-6));
      expect(result.speed, closeTo(343 * 1.05, 1e-6));
    });

    test('ketidakpastian kecepatan merambat secara kuadratur', () {
      const double dl = 0.0125;
      const double dt = 4e-6;
      final MeasurementResult result = _evaluate(
        rulerA: 0,
        rulerB: lambda,
        timeA: 0,
        timeB: 1 / 3,
        metersPerPixel: dl,
        secondsPerPixel: dt,
      );
      final double expectedRelative = math.sqrt(
        math.pow(dl / lambda, 2) + math.pow(dt / (1 / 440), 2),
      );
      expect(result.speedUncertainty, closeTo(result.speed! * expectedRelative, 1e-9));
      expect(result.frequencyUncertainty, closeTo(dt * 440 * 440, 1e-6));
    });

    test('hanya λ atau hanya T: kecepatan tidak dihitung', () {
      final MeasurementResult onlyLength = _evaluate(rulerA: 0, rulerB: 1);
      expect(onlyLength.wavelength, isNotNull);
      expect(onlyLength.period, isNull);
      expect(onlyLength.speed, isNull);
      expect(onlyLength.speedDeviationPercent, isNull);

      final MeasurementResult onlyTime = _evaluate(timeA: 0, timeB: 0.3);
      expect(onlyTime.period, isNotNull);
      expect(onlyTime.wavelength, isNull);
      expect(onlyTime.speed, isNull);
    });

    test('tanpa penanda tidak ada nilai teramati dan hasil kosong', () {
      final MeasurementResult empty = _evaluate();
      expect(empty.isEmpty, isTrue);
      expect(empty.speed, isNull);
    });

    test('deterministik: masukan sama selalu memberi hasil sama', () {
      final MeasurementResult first = _evaluate(rulerA: 0.2, rulerB: 1.1, timeA: 0.1, timeB: 0.45);
      final MeasurementResult second = _evaluate(rulerA: 0.2, rulerB: 1.1, timeA: 0.1, timeB: 0.45);
      expect(first, second);
      expect(first.speed, second.speed);
    });

    test('periode teramati bergantung pada frekuensi yang diatur', () {
      final MeasurementResult low = _evaluate(frequency: 200, timeA: 0, timeB: 1 / 3);
      final MeasurementResult high = _evaluate(frequency: 1000, timeA: 0, timeB: 1 / 3);
      expect(low.period, closeTo(1 / 200, 1e-12));
      expect(high.period, closeTo(1 / 1000, 1e-12));
    });
  });

  group('MeasureState', () {
    test('copyWith dapat mengosongkan penanda dengan null eksplisit', () {
      const MeasureState state = MeasureState(rulerA: 0.5, rulerB: 1.0, timeA: 0.1, timeB: 0.2);
      final MeasureState partial = state.copyWith(rulerA: null);
      expect(partial.rulerA, isNull);
      expect(partial.rulerB, 1.0);
      expect(partial.timeA, 0.1);
      expect(state.copyWith().rulerA, 0.5);
    });

    test('cleared menghapus penanda dan catatan tetapi mempertahankan frekuensi', () {
      final MeasureState state = const MeasureState(
        frequency: 700,
        rulerA: 0.5,
        rulerB: 1.0,
        snapToCrest: true,
      ).copyWith(records: <MeasurementResult>[const MeasurementResult(configuredFrequency: 700)]);
      final MeasureState cleared = state.cleared();
      expect(cleared.hasMarkers, isFalse);
      expect(cleared.records, isEmpty);
      expect(cleared.frequency, 700);
      expect(cleared.snapToCrest, isTrue);
    });
  });
}
