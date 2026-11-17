import 'dart:math' as math;

import 'package:app/features/virtual_lab/physics/wave_equation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WaveEquation', () {
    final WaveEquation wave = WaveEquation(amplitude: 0.5, frequency: 440);

    test('besaran turunan mengikuti f dan v', () {
      expect(wave.period, closeTo(1 / 440, 1e-12));
      expect(wave.wavelength, closeTo(343 / 440, 1e-12));
      expect(wave.angularFrequency, closeTo(2 * math.pi * 440, 1e-9));
      expect(wave.waveNumber, closeTo(2 * math.pi / wave.wavelength, 1e-12));
    });

    test('y(0,0) = 0 untuk fase awal nol dan y = A sin(φ) bila φ ≠ 0', () {
      expect(wave.displacement(0, 0), closeTo(0, 1e-12));
      final WaveEquation shifted = WaveEquation(amplitude: 0.5, frequency: 440, phase: math.pi / 2);
      expect(shifted.displacement(0, 0), closeTo(0.5, 1e-12));
    });

    test('periodik terhadap waktu dengan periode T', () {
      for (final double x in <double>[0, 0.3, 1.7, 3.9]) {
        for (final double t in <double>[0, 0.0007, 0.0123]) {
          expect(wave.displacement(x, t + wave.period), closeTo(wave.displacement(x, t), 1e-9));
        }
      }
    });

    test('periodik terhadap ruang dengan periode λ', () {
      for (final double x in <double>[0, 0.2, 1.1]) {
        expect(
          wave.displacement(x + wave.wavelength, 0.004),
          closeTo(wave.displacement(x, 0.004), 1e-9),
        );
      }
    });

    test('merambat ke +x dengan kecepatan v tanpa bergantung frame rate', () {
      for (final double dt in <double>[1e-6, 1 / 60, 0.0123]) {
        expect(
          wave.displacement(1.0 + wave.speed * dt, 0.002 + dt),
          closeTo(wave.displacement(1.0, 0.002), 1e-9),
        );
      }
    });

    test('simpangan tidak pernah melebihi amplitudo', () {
      for (double x = 0; x <= 4; x += 0.013) {
        expect(wave.displacement(x, 0.0031).abs(), lessThanOrEqualTo(0.5 + 1e-12));
      }
    });

    test('amplitudo lebih besar memberi simpangan lebih besar secara proporsional', () {
      final WaveEquation doubled = WaveEquation(amplitude: 1.0, frequency: 440);
      expect(doubled.displacement(0.4, 0.001), closeTo(2 * wave.displacement(0.4, 0.001), 1e-12));
    });

    test('amplitudo nol memberi gelombang datar', () {
      final WaveEquation flat = WaveEquation(amplitude: 0, frequency: 440);
      expect(flat.displacement(1.2, 0.5), 0);
    });

    test('frekuensi dua kali lipat menghasilkan osilasi dua kali lebih banyak per waktu', () {
      int crossings(WaveEquation w) {
        int count = 0;
        double previous = w.displacement(1.0, 0);
        for (int i = 1; i <= 20000; i++) {
          final double current = w.displacement(1.0, i * 1e-6);
          if (previous < 0 && current >= 0) count++;
          previous = current;
        }
        return count;
      }

      final int low = crossings(wave);
      final int high = crossings(WaveEquation(amplitude: 0.5, frequency: 880));
      expect(low, inInclusiveRange(8, 9));
      expect(high, inInclusiveRange(17, 18));
      expect(high / low, closeTo(2, 0.3));
    });

    test('nearestCrest dan nextCrestAtOrAfter jatuh tepat di puncak', () {
      for (final double t in <double>[0, 0.001, 0.0047]) {
        for (final double x in <double>[0.1, 1.234, 3.0]) {
          expect(wave.displacement(wave.nearestCrest(x, t), t), closeTo(0.5, 1e-9));
          final double next = wave.nextCrestAtOrAfter(x, t);
          expect(next, greaterThanOrEqualTo(x - 1e-12));
          expect(next - x, lessThan(wave.wavelength + 1e-12));
          expect(wave.displacement(next, t), closeTo(0.5, 1e-9));
        }
      }
    });

    test('nearestCrestTime jatuh tepat di puncak pada titik tetap', () {
      for (final double tau in <double>[0, 0.0003, 0.0011]) {
        final double crest = wave.nearestCrestTime(1.0, tau);
        expect(wave.displacement(1.0, crest), closeTo(0.5, 1e-9));
        expect((crest - tau).abs(), lessThanOrEqualTo(wave.period / 2 + 1e-12));
      }
    });

    test('masukan tidak valid ditolak', () {
      expect(() => WaveEquation(amplitude: -0.1, frequency: 440), throwsArgumentError);
      expect(() => WaveEquation(amplitude: 0.5, frequency: 0), throwsArgumentError);
      expect(
        () => WaveEquation(amplitude: 0.5, frequency: 440, phase: double.nan),
        throwsArgumentError,
      );
    });
  });
}
