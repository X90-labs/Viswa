import 'dart:math' as math;

import 'package:app/features/virtual_lab/physics/wave_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WaveCalculator', () {
    test('periode T = 1 / f', () {
      expect(WaveCalculator.period(100), closeTo(0.01, 1e-12));
      expect(WaveCalculator.period(440), closeTo(1 / 440, 1e-12));
      expect(WaveCalculator.period(2000), closeTo(0.0005, 1e-12));
    });

    test('frekuensi dari periode adalah kebalikan periode', () {
      for (final double f in <double>[100, 440, 1234, 2000]) {
        expect(WaveCalculator.frequencyFromPeriod(WaveCalculator.period(f)), closeTo(f, 1e-9));
      }
    });

    test('panjang gelombang λ = v / f memakai 343 m/s sebagai bawaan', () {
      expect(WaveCalculator.soundSpeed, 343);
      expect(WaveCalculator.wavelength(frequency: 440), closeTo(343 / 440, 1e-12));
      expect(WaveCalculator.wavelength(frequency: 343), closeTo(1.0, 1e-12));
      expect(WaveCalculator.wavelength(frequency: 100, speed: 200), closeTo(2.0, 1e-12));
    });

    test('v = f · λ konsisten dengan λ = v / f', () {
      for (final double f in <double>[100, 440, 2000]) {
        final double lambda = WaveCalculator.wavelength(frequency: f);
        expect(WaveCalculator.speed(frequency: f, wavelength: lambda), closeTo(343, 1e-9));
        expect(
          WaveCalculator.speedFromPeriod(wavelength: lambda, period: WaveCalculator.period(f)),
          closeTo(343, 1e-9),
        );
      }
    });

    test('ω = 2πf dan k = 2π / λ, serta k = ω / v', () {
      const double f = 440;
      final double lambda = WaveCalculator.wavelength(frequency: f);
      final double omega = WaveCalculator.angularFrequency(f);
      final double k = WaveCalculator.waveNumber(lambda);
      expect(omega, closeTo(2 * math.pi * 440, 1e-9));
      expect(k, closeTo(2 * math.pi / lambda, 1e-12));
      expect(k, closeTo(omega / WaveCalculator.soundSpeed, 1e-9));
    });

    test('frekuensi lebih tinggi memberi periode dan λ lebih kecil', () {
      expect(WaveCalculator.period(880), lessThan(WaveCalculator.period(440)));
      expect(
        WaveCalculator.wavelength(frequency: 880),
        lessThan(WaveCalculator.wavelength(frequency: 440)),
      );
    });

    test('masukan tidak valid ditolak, bukan diganti nilai arbitrer', () {
      for (final double bad in <double>[0, -1, double.nan, double.infinity]) {
        expect(() => WaveCalculator.period(bad), throwsArgumentError);
        expect(() => WaveCalculator.wavelength(frequency: bad), throwsArgumentError);
        expect(() => WaveCalculator.angularFrequency(bad), throwsArgumentError);
        expect(() => WaveCalculator.waveNumber(bad), throwsArgumentError);
        expect(() => WaveCalculator.speed(frequency: 440, wavelength: bad), throwsArgumentError);
      }
      expect(() => WaveCalculator.wavelength(frequency: 440, speed: 0), throwsArgumentError);
    });
  });
}
