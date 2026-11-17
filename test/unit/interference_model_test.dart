import 'dart:math' as math;

import 'package:app/features/virtual_lab/physics/interference_model.dart';
import 'package:app/features/virtual_lab/physics/vec2.dart';
import 'package:flutter_test/flutter_test.dart';

InterferenceModel _model({
  double separation = 1.0,
  double f1 = 440,
  double f2 = 440,
  double a1 = 0.5,
  double a2 = 0.5,
  double phase = 0,
  bool attenuation = false,
}) => InterferenceModel(
  first: WaveSource(position: Vec2(-separation / 2, 0), frequency: f1, amplitude: a1),
  second: WaveSource(position: Vec2(separation / 2, 0), frequency: f2, amplitude: a2, phase: phase),
  distanceAttenuation: attenuation,
);

void main() {
  group('superposisi', () {
    test('medan total adalah jumlah kontribusi masing-masing sumber', () {
      final InterferenceModel both = _model();
      final InterferenceModel onlyFirst = _model(a2: 0);
      final InterferenceModel onlySecond = _model(a1: 0);
      for (final Vec2 p in <Vec2>[const Vec2(0.3, 0.9), const Vec2(-1.2, 1.7), const Vec2(2, -1)]) {
        for (final double t in <double>[0, 0.0004, 0.0019]) {
          expect(
            both.fieldAt(p, t),
            closeTo(onlyFirst.fieldAt(p, t) + onlySecond.fieldAt(p, t), 1e-12),
          );
        }
      }
    });

    test('linear terhadap amplitudo', () {
      final InterferenceModel base = _model(a1: 0.25, a2: 0.25);
      final InterferenceModel doubled = _model(a1: 0.5, a2: 0.5);
      const Vec2 p = Vec2(0.7, 1.1);
      expect(doubled.fieldAt(p, 0.001), closeTo(2 * base.fieldAt(p, 0.001), 1e-12));
    });

    test('amplitudo nol di kedua sumber memberi medan nol', () {
      final InterferenceModel silent = _model(a1: 0, a2: 0);
      expect(silent.fieldAt(const Vec2(1, 1), 0.002), 0);
      expect(silent.read(const Vec2(1, 1), 0.002).amplitudeRatio, 0);
    });
  });

  group('interferensi dua sumber sefase', () {
    test('di garis bagi tegak lurus: konstruktif dengan amplitudo A₁ + A₂', () {
      final InterferenceModel model = _model();
      for (final double y in <double>[0.5, 1.6, 3.0]) {
        final InterferenceReading reading = model.read(Vec2(0, y), 0.0013);
        expect(reading.pathDifference, closeTo(0, 1e-12));
        expect(reading.kind, InterferenceKind.constructive);
        expect(model.steadyAmplitudeAt(Vec2(0, y)), closeTo(1.0, 1e-9));
        expect(reading.amplitudeRatio, closeTo(1.0, 1e-9));
      }
    });

    test('selisih lintasan λ/2 memberi destruktif dan amplitudo nol', () {
      final InterferenceModel model = _model();
      final double halfLambda = model.wavelengthOf(model.first) / 2;
      final List<NodalCurve> curves = model.nodalCurves(destructive: true, extent: 4);
      final NodalCurve firstOrder = curves.firstWhere((NodalCurve c) {
        final Vec2 mid = c.points[c.points.length ~/ 2];
        final double delta =
            mid.distanceTo(model.second.position) - mid.distanceTo(model.first.position);
        return (delta.abs() - halfLambda).abs() < 1e-6;
      });
      for (final Vec2 p in firstOrder.points) {
        expect(model.steadyAmplitudeAt(p), closeTo(0, 1e-6));
        expect(model.read(p, 0.0007).kind, InterferenceKind.destructive);
      }
    });

    test('rasio amplitudo resultan: 1 pada konstruktif, 0 pada destruktif', () {
      final InterferenceModel model = _model();
      final NodalCurve destructive = model.nodalCurves(destructive: true, extent: 4).first;
      final NodalCurve constructive = model.nodalCurves(destructive: false, extent: 4).first;
      expect(model.read(destructive.points[10], 0).amplitudeRatio, closeTo(0, 1e-6));
      expect(model.read(constructive.points[10], 0).amplitudeRatio, closeTo(1, 1e-6));
    });
  });

  group('garis simpul (hiperbola)', () {
    test('semua titik pada kurva konstruktif benar-benar konstruktif', () {
      final InterferenceModel model = _model(separation: 2.0, f1: 600, f2: 600);
      final List<NodalCurve> curves = model.nodalCurves(destructive: false, extent: 3);
      expect(curves, isNotEmpty);
      for (final NodalCurve curve in curves) {
        for (final Vec2 p in curve.points) {
          expect(model.steadyAmplitudeAt(p), closeTo(1.0, 1e-6));
        }
      }
    });

    test('semua titik pada kurva destruktif memiliki amplitudo nol untuk A₁ = A₂', () {
      final InterferenceModel model = _model(separation: 2.0, f1: 600, f2: 600);
      for (final NodalCurve curve in model.nodalCurves(destructive: true, extent: 3)) {
        for (final Vec2 p in curve.points) {
          expect(model.steadyAmplitudeAt(p), closeTo(0, 1e-6));
        }
      }
    });

    test('kurva simpul tetap benar untuk fase relatif tak nol (pola tidak lagi simetris)', () {
      for (final double phase in <double>[0.7, 1.1, math.pi / 2, 2.4, 4.0, 5.5]) {
        final InterferenceModel model = _model(separation: 1.6, f1: 500, f2: 500, phase: phase);
        final List<NodalCurve> constructive = model.nodalCurves(destructive: false, extent: 3);
        final List<NodalCurve> destructive = model.nodalCurves(destructive: true, extent: 3);
        expect(constructive, isNotEmpty);
        expect(destructive, isNotEmpty);
        for (final NodalCurve curve in constructive) {
          for (final Vec2 p in curve.points) {
            expect(
              model.steadyAmplitudeAt(p),
              closeTo(1.0, 1e-6),
              reason: 'φ=$phase m=${curve.order}',
            );
          }
        }
        for (final NodalCurve curve in destructive) {
          for (final Vec2 p in curve.points) {
            expect(
              model.steadyAmplitudeAt(p),
              closeTo(0, 1e-6),
              reason: 'φ=$phase m=${curve.order}',
            );
          }
        }
      }
    });

    test('fase relatif menggeser pola ke arah sumber yang tertinggal', () {
      final InterferenceModel shifted = _model(separation: 1.6, phase: 1.2);
      final NodalCurve center = shifted
          .nodalCurves(destructive: false, extent: 3)
          .firstWhere((NodalCurve c) => c.order == 0);
      final Vec2 mid = center.points[center.points.length ~/ 2];
      expect(mid.x.abs(), greaterThan(1e-3));
      final double delta =
          mid.distanceTo(shifted.second.position) - mid.distanceTo(shifted.first.position);
      expect(delta, closeTo(-(343 / 440) * 1.2 / (2 * math.pi), 1e-9));
    });

    test('kurva destruktif memiliki amplitudo minimum |A₁ − A₂| bila amplitudo berbeda', () {
      final InterferenceModel model = _model(a1: 0.8, a2: 0.3);
      final NodalCurve curve = model.nodalCurves(destructive: true, extent: 3).first;
      expect(model.steadyAmplitudeAt(curve.points[20]), closeTo(0.5, 1e-6));
    });

    test('fase relatif π menukar peran konstruktif dan destruktif', () {
      final InterferenceModel inPhase = _model();
      final InterferenceModel opposed = _model(phase: math.pi);
      const Vec2 bisector = Vec2(0, 1.2);
      expect(inPhase.read(bisector, 0).kind, InterferenceKind.constructive);
      expect(opposed.read(bisector, 0).kind, InterferenceKind.destructive);
      expect(opposed.steadyAmplitudeAt(bisector), closeTo(0, 1e-9));
    });

    test('jumlah garis simpul bertambah bila jarak sumber membesar', () {
      final int near = _model(separation: 0.5).nodalCurves(destructive: true, extent: 3).length;
      final int far = _model(separation: 2.5).nodalCurves(destructive: true, extent: 3).length;
      expect(far, greaterThan(near));
    });

    test('garis simpul menolak frekuensi berbeda karena pola tidak tetap', () {
      final InterferenceModel model = _model(f1: 440, f2: 450);
      expect(() => model.nodalCurves(destructive: true, extent: 3), throwsStateError);
      expect(() => model.steadyAmplitudeAt(const Vec2(0, 1)), throwsStateError);
    });
  });

  group('klasifikasi dan pembacaan probe', () {
    test('batas toleransi 20° memisahkan konstruktif dan sebagian', () {
      InterferenceReading at(double radians) {
        final InterferenceModel model = InterferenceModel(
          first: const WaveSource(position: Vec2.zero, frequency: 440, amplitude: 0.5),
          second: WaveSource(position: Vec2.zero, frequency: 440, amplitude: 0.5, phase: radians),
        );
        return model.read(const Vec2(1, 0), 0);
      }

      expect(at(0.3).kind, InterferenceKind.constructive);
      expect(at(0.4).kind, InterferenceKind.partial);
      expect(at(math.pi / 2).kind, InterferenceKind.partial);
      expect(at(math.pi - 0.3).kind, InterferenceKind.destructive);
      expect(at(math.pi - 0.4).kind, InterferenceKind.partial);
    });

    test('r₁, r₂, Δr dan Δr/λ dihitung dari geometri', () {
      final InterferenceModel model = _model();
      const Vec2 p = Vec2(1.0, 1.0);
      final InterferenceReading reading = model.read(p, 0);
      expect(reading.distanceToFirst, closeTo(math.sqrt(1.5 * 1.5 + 1), 1e-12));
      expect(reading.distanceToSecond, closeTo(math.sqrt(0.5 * 0.5 + 1), 1e-12));
      expect(
        reading.pathDifference,
        closeTo(reading.distanceToFirst - reading.distanceToSecond, 1e-12),
      );
      expect(
        reading.pathDifferenceInWavelengths,
        closeTo(reading.pathDifference / (343 / 440), 1e-12),
      );
    });

    test('Δr/λ tidak bermakna bila frekuensi berbeda', () {
      expect(
        _model(f1: 440, f2: 450).read(const Vec2(1, 1), 0).pathDifferenceInWavelengths,
        isNull,
      );
    });
  });

  group('frekuensi berbeda (pelayangan)', () {
    test('amplitudo medan berosilasi antara 2A dan hampir nol pada periode layangan', () {
      final InterferenceModel model = _model(f1: 440, f2: 450);
      const Vec2 p = Vec2(0, 1.0);
      double maxAbs = 0;
      double minEnvelope = double.infinity;
      const double dt = 1 / (20 * 450);
      for (double t = 0; t <= 0.1; t += dt) {
        maxAbs = math.max(maxAbs, model.fieldAt(p, t).abs());
      }
      for (double t = 0.0; t <= 0.1; t += 0.005) {
        double localMax = 0;
        for (double s = t; s < t + 0.0045; s += dt) {
          localMax = math.max(localMax, model.fieldAt(p, s).abs());
        }
        minEnvelope = math.min(minEnvelope, localMax);
      }
      expect(maxAbs, greaterThan(0.97));
      expect(minEnvelope, lessThan(0.45));
    });
  });

  group('peredaman jarak (opsional)', () {
    test('mati secara bawaan: amplitudo tidak bergantung jarak', () {
      final InterferenceModel model = _model(a2: 0);
      expect(model.attenuation(0), 1);
      expect(model.attenuation(10), 1);
    });

    test('aktif: amplitudo diredam 1/√(1 + r)', () {
      final InterferenceModel model = _model(a1: 0.5, a2: 0, attenuation: true);
      const Vec2 p = Vec2(3, 0);
      final double r = p.distanceTo(model.first.position);
      expect(model.steadyAmplitudeAt(p), closeTo(0.5 / math.sqrt(1 + r), 1e-12));
    });
  });
}
