import 'dart:math' as math;

import 'package:app/features/virtual_lab/domain/lab_world.dart';
import 'package:app/features/virtual_lab/physics/reflection_model.dart';
import 'package:app/features/virtual_lab/physics/vec2.dart';
import 'package:flutter_test/flutter_test.dart';

ReflectionGeometry _wall({double distance = 2.0, double angle = 0, double half = 1.8}) =>
    ReflectionGeometry(
      source: Vec2.zero,
      wallDistance: distance,
      wallAngleDegrees: angle,
      wallHalfLength: half,
    );

void main() {
  group('geometri dinding', () {
    test('dinding tegak: sumber bayangan adalah pencerminan terhadap garis x = jarak', () {
      final ReflectionGeometry wall = _wall(distance: 2.0);
      expect(wall.imageSource.x, closeTo(4.0, 1e-12));
      expect(wall.imageSource.y, closeTo(0, 1e-12));
    });

    test('dinding miring: titik tengah sumber–bayangan tepat di garis dinding', () {
      for (final double angle in <double>[-45, -20, 10, 30, 45]) {
        final ReflectionGeometry wall = _wall(distance: 1.5, angle: angle);
        final Vec2 midpoint = (Vec2.zero + wall.imageSource) * 0.5;
        expect((midpoint - wall.pivot).dot(wall.normal), closeTo(0, 1e-9));
        expect(
          wall.imageSource.distanceTo(wall.pivot),
          closeTo(Vec2.zero.distanceTo(wall.pivot), 1e-9),
        );
      }
    });

    test('pencerminan dua kali mengembalikan titik semula', () {
      final ReflectionGeometry wall = _wall(distance: 1.2, angle: 33);
      const Vec2 p = Vec2(0.4, -0.9);
      final Vec2 twice = wall.mirror(wall.mirror(p));
      expect(twice.x, closeTo(p.x, 1e-9));
      expect(twice.y, closeTo(p.y, 1e-9));
    });

    test('titik di sisi sumber terdeteksi, dan pushInFront menjaga margin', () {
      final ReflectionGeometry wall = _wall(distance: 1.0, angle: 45);
      expect(wall.isInFront(Vec2.zero), isTrue);
      const Vec2 behind = Vec2(2.0, 2.0);
      expect(wall.isInFront(behind), isFalse);
      final Vec2 pushed = wall.pushInFront(behind);
      expect(wall.isInFront(pushed, margin: LabWorld.wallReceiverMargin - 1e-9), isTrue);
      expect(wall.pushInFront(Vec2.zero), Vec2.zero);
    });
  });

  group('hukum pemantulan', () {
    test('sudut datang = sudut pantul untuk banyak orientasi dan penerima', () {
      for (final double angle in <double>[-45, -30, -10, 0, 15, 30, 45]) {
        final ReflectionGeometry wall = _wall(distance: 2.0, angle: angle);
        for (final Vec2 receiver in <Vec2>[
          const Vec2(0, 1.5),
          const Vec2(0.2, -1.2),
          const Vec2(0.8, 0.3),
          const Vec2(-0.4, -0.7),
        ]) {
          final SpecularPath? path = wall.specularPathTo(receiver);
          if (path == null) continue;
          expect(path.incidenceAngle, closeTo(path.reflectionAngle, 1e-9));
        }
      }
    });

    test('jalur terdefinisi untuk geometri bawaan dan titik pantul berada di dinding', () {
      final ReflectionGeometry wall = _wall();
      final SpecularPath path = wall.specularPathTo(const Vec2(0, 1.5))!;
      expect(path.hitPoint.x, closeTo(2.0, 1e-9));
      expect(path.hitPoint.y, closeTo(0.75, 1e-9));
      expect(path.incidentLength, closeTo(math.sqrt(4 + 0.5625), 1e-9));
      expect(path.totalLength, closeTo(wall.imageSource.distanceTo(const Vec2(0, 1.5)), 1e-9));
    });

    test('arah pantul memenuhi r = d − 2(d·n)n dan mengarah ke penerima', () {
      final ReflectionGeometry wall = _wall(distance: 2.0, angle: 25);
      final SpecularPath path = wall.specularPathTo(const Vec2(0.1, 1.4))!;
      final Vec2 incident = (path.hitPoint - Vec2.zero).normalized();
      final Vec2 reflected = incident - wall.normal * (2 * incident.dot(wall.normal));
      final Vec2 toReceiver = (const Vec2(0.1, 1.4) - path.hitPoint).normalized();
      expect(reflected.x, closeTo(toReceiver.x, 1e-9));
      expect(reflected.y, closeTo(toReceiver.y, 1e-9));
    });

    test('sinar ke titik poros dinding tegak miring θ memberi sudut datang |θ|', () {
      for (final double angle in <double>[10, 20, 45]) {
        final ReflectionGeometry wall = _wall(distance: 2.0, angle: angle);
        final double theta = angle * math.pi / 180;
        final Vec2 incident = (wall.pivot - Vec2.zero).normalized();
        final Vec2 reflected = incident - wall.normal * (2 * incident.dot(wall.normal));
        final Vec2 receiver = wall.pivot + reflected * 1.5;
        final SpecularPath path = wall.specularPathTo(receiver)!;
        expect(path.hitPoint.distanceTo(wall.pivot), closeTo(0, 1e-9));
        expect(path.incidenceAngle, closeTo(theta, 1e-9));
        expect(path.reflectionAngle, closeTo(theta, 1e-9));
      }
    });

    test('waktu tiba = panjang lintasan / 343 dan lebih lama dari jalur langsung', () {
      final ReflectionGeometry wall = _wall();
      final SpecularPath path = wall.specularPathTo(const Vec2(0, 1.5))!;
      expect(path.arrivalTime(343), closeTo(path.totalLength / 343, 1e-12));
      expect(path.directArrivalTime(343), closeTo(1.5 / 343, 1e-12));
      expect(path.arrivalTime(343), greaterThan(path.directArrivalTime(343)));
    });

    test('tidak ada pantulan bila penerima di belakang dinding', () {
      expect(_wall().specularPathTo(const Vec2(3, 0)), isNull);
    });

    test('tidak ada pantulan spekular bila titik pantul jatuh di luar ujung dinding', () {
      final ReflectionGeometry shortWall = _wall(half: 0.3);
      expect(shortWall.specularPathTo(const Vec2(0, 1.8)), isNull);
      expect(_wall(half: 1.8).specularPathTo(const Vec2(0, 1.8)), isNotNull);
    });
  });

  group('pembatasan oleh dinding berhingga', () {
    test('rayWallDistance mengenai dinding tegak pada jarak yang benar', () {
      final ReflectionGeometry wall = _wall(distance: 2.0);
      expect(wall.rayWallDistance(Vec2.zero, const Vec2(1, 0)), closeTo(2.0, 1e-12));
      expect(wall.rayWallDistance(Vec2.zero, const Vec2(-1, 0)), isNull);
      expect(wall.rayWallDistance(const Vec2(0, 5), const Vec2(1, 0)), isNull);
    });

    test('bayangan dinding: titik di belakang dinding tidak dicapai gelombang datang', () {
      final ReflectionGeometry wall = _wall(distance: 2.0);
      expect(wall.incidentReaches(const Vec2(1.0, 0.5)), isTrue);
      expect(wall.incidentReaches(const Vec2(3.0, 0.2)), isFalse);
      expect(wall.incidentReaches(const Vec2(3.0, 3.5)), isTrue);
    });

    test('gelombang pantul hanya mencapai titik di depan dinding dalam baji pantul', () {
      final ReflectionGeometry wall = _wall(distance: 2.0);
      expect(wall.reflectedReaches(const Vec2(1.0, 0.5)), isTrue);
      expect(wall.reflectedReaches(const Vec2(3.0, 0.5)), isFalse);
      expect(wall.reflectedReaches(const Vec2(0.1, 6.0)), isFalse);
    });
  });

  group('mode pulsa', () {
    test('radius pulsa tumbuh sebesar v·Δt dan nol saat dikirim', () {
      final ReflectionGeometry wall = _wall();
      expect(wall.pulseRadius(now: 0.01, startedAt: 0.01), 0);
      expect(wall.pulseRadius(now: 0.011, startedAt: 0.01), closeTo(0.343, 1e-9));
    });

    test('radius keluar medan menutup seluruh jangkauan sumber dan bayangan', () {
      final ReflectionGeometry wall = _wall();
      final double exit = wall.pulseExitRadius(LabWorld.reflection);
      expect(exit, greaterThanOrEqualTo(LabWorld.reflection.farthestCornerDistance(Vec2.zero)));
      expect(
        exit,
        greaterThanOrEqualTo(LabWorld.reflection.farthestCornerDistance(wall.imageSource)),
      );
    });
  });
}
