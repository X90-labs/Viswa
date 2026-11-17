import 'dart:math' as math;

import 'package:app/features/virtual_lab/physics/pressure_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PressureModel', () {
    final PressureModel model = PressureModel(frequency: 440, amplitudePercent: 80);

    test('tekanan berbeda fase 90° dengan simpangan', () {
      const double t = 0.0009;
      for (double x = 0; x <= 4; x += 0.011) {
        final double xi = model.displacement(x, t);
        final double p = model.relativePressure(x, t);
        final double a = model.amplitudeFraction;
        final double xiNorm = xi / model.displacementAmplitude;
        final double pNorm = p / a;
        expect(xiNorm * xiNorm + pNorm * pNorm, closeTo(1.0, 1e-9));
      }
    });

    test('simpangan maksimum bertepatan dengan tekanan nol, dan sebaliknya', () {
      const double x = 1.3;
      final double crestTime = (model.waveNumber * x - math.pi / 2) / model.angularFrequency;
      expect(model.displacement(x, crestTime).abs(), closeTo(model.displacementAmplitude, 1e-9));
      expect(model.relativePressure(x, crestTime), closeTo(0, 1e-9));

      final double pressureTime = (model.waveNumber * x - math.pi) / model.angularFrequency;
      expect(model.displacement(x, pressureTime), closeTo(0, 1e-9));
      expect(model.relativePressure(x, pressureTime).abs(), closeTo(model.amplitudeFraction, 1e-9));
    });

    test('tekanan relatif dibatasi oleh amplitudo dan persennya konsisten', () {
      for (double t = 0; t < 0.01; t += 0.0003) {
        for (double x = 0; x <= 4; x += 0.2) {
          expect(model.relativePressurePercent(x, t).abs(), lessThanOrEqualTo(80 + 1e-9));
          expect(
            model.relativePressurePercent(x, t),
            closeTo(model.relativePressure(x, t) * 100, 1e-9),
          );
        }
      }
    });

    test('amplitudo nol tidak menghasilkan simpangan maupun variasi tekanan', () {
      final PressureModel flat = PressureModel(frequency: 440, amplitudePercent: 0);
      expect(flat.displacement(1, 0.001), 0);
      expect(flat.relativePressure(1, 0.001), 0);
    });

    test('partikel hanya bergetar di sekitar posisi setimbang tanpa hanyut', () {
      const double x0 = 1.7;
      double sum = 0;
      double maxAbs = 0;
      const int samples = 2000;
      for (int i = 0; i < samples; i++) {
        final double t = model.period * i / samples;
        final double xi = model.displacement(x0, t);
        sum += xi;
        maxAbs = math.max(maxAbs, xi.abs());
      }
      expect(sum / samples, closeTo(0, 1e-9));
      expect(maxAbs, lessThanOrEqualTo(model.displacementAmplitude + 1e-12));
    });

    test('partikel tidak pernah saling melintasi pada amplitudo 100% di seluruh frekuensi', () {
      final ParticleField field = ParticleField.lattice(length: 4.0);
      for (final double f in <double>[100, 440, 1000, 2000]) {
        final PressureModel full = PressureModel(frequency: f, amplitudePercent: 100);
        for (double t = 0; t < 3 * full.period; t += full.period / 17) {
          double previous = double.negativeInfinity;
          for (int col = 0; col < field.columns; col++) {
            final double x0 = field.equilibriumX[col];
            final double shown = x0 + full.displacement(x0, t);
            expect(shown, greaterThan(previous));
            previous = shown;
          }
        }
      }
    });

    test('kompresi muncul di tempat partikel merapat dan rarefaksi di tempat merenggang', () {
      final PressureModel full = PressureModel(frequency: 440, amplitudePercent: 100);
      final ParticleField field = ParticleField.lattice(length: 4.0);
      const double t = 0.0004;
      final double dx = field.spacing;
      for (int col = 0; col < field.columns - 1; col++) {
        final double a = field.equilibriumX[col];
        final double b = field.equilibriumX[col + 1];
        final double shownSpacing = (b + full.displacement(b, t)) - (a + full.displacement(a, t));
        final double compressionOfSpacing = (shownSpacing - dx) / dx;
        final double pressure = full.relativePressure((a + b) / 2, t);
        expect(compressionOfSpacing, closeTo(-PressureModel.maxStrain * pressure, 0.01));
      }
    });

    test('piston mengikuti simpangan di x = 0', () {
      expect(model.pistonDisplacement(0.0005), closeTo(model.displacement(0, 0.0005), 1e-15));
    });

    test('masukan tidak valid ditolak', () {
      expect(() => PressureModel(frequency: 440, amplitudePercent: 101), throwsArgumentError);
      expect(() => PressureModel(frequency: 440, amplitudePercent: -1), throwsArgumentError);
      expect(() => PressureModel(frequency: 0, amplitudePercent: 50), throwsArgumentError);
    });
  });

  group('ParticleField', () {
    test('jumlah partikel berada dalam rentang spesifikasi 300–600', () {
      final ParticleField field = ParticleField.lattice(length: 4.0);
      expect(field.count, inInclusiveRange(300, 600));
      expect(field.count, field.columns * field.rows);
    });

    test('deterministik untuk seed yang sama dan berbeda untuk seed lain', () {
      final ParticleField a = ParticleField.lattice(length: 4.0, seed: 3);
      final ParticleField b = ParticleField.lattice(length: 4.0, seed: 3);
      final ParticleField c = ParticleField.lattice(length: 4.0, seed: 4);
      expect(a.rowFraction, b.rowFraction);
      expect(a.rowFraction, isNot(c.rowFraction));
    });

    test('posisi setimbang seragam di dalam tabung dan baris di dalam (0,1)', () {
      final ParticleField field = ParticleField.lattice(length: 4.0);
      expect(field.equilibriumX.first, closeTo(field.spacing / 2, 1e-12));
      expect(field.equilibriumX[field.columns - 1], closeTo(4.0 - field.spacing / 2, 1e-12));
      for (final double y in field.rowFraction) {
        expect(y, greaterThan(0));
        expect(y, lessThan(1));
      }
    });
  });
}
