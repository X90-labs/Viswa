import 'dart:math' as math;

import '../domain/lab_world.dart';
import 'vec2.dart';
import 'wave_calculator.dart';

class SpecularPath {
  const SpecularPath({
    required this.hitPoint,
    required this.incidenceAngle,
    required this.reflectionAngle,
    required this.incidentLength,
    required this.reflectedLength,
    required this.directLength,
  });

  final Vec2 hitPoint;
  final double incidenceAngle;
  final double reflectionAngle;
  final double incidentLength;
  final double reflectedLength;
  final double directLength;

  double get totalLength => incidentLength + reflectedLength;

  double arrivalTime(double speed) => totalLength / speed;

  double directArrivalTime(double speed) => directLength / speed;
}

class ReflectionGeometry {
  ReflectionGeometry({
    required this.source,
    required this.wallDistance,
    required this.wallAngleDegrees,
    this.wallHalfLength = LabWorld.wallHalfLength,
  });

  final Vec2 source;
  final double wallDistance;
  final double wallAngleDegrees;
  final double wallHalfLength;

  late final double wallAngle = wallAngleDegrees * math.pi / 180;
  late final Vec2 pivot = Vec2(source.x + wallDistance, source.y);
  late final Vec2 normal = Vec2(math.cos(wallAngle), math.sin(wallAngle));
  late final Vec2 tangent = Vec2(-math.sin(wallAngle), math.cos(wallAngle));
  late final Vec2 wallStart = pivot - tangent * wallHalfLength;
  late final Vec2 wallEnd = pivot + tangent * wallHalfLength;
  late final Vec2 imageSource = mirror(source);

  Vec2 mirror(Vec2 point) {
    final double signedDistance = (point - pivot).dot(normal);
    return point - normal * (2 * signedDistance);
  }

  bool isInFront(Vec2 point, {double margin = 0}) => (point - pivot).dot(normal) < -margin;

  Vec2 pushInFront(Vec2 point, {double margin = LabWorld.wallReceiverMargin}) {
    final double signedDistance = (point - pivot).dot(normal);
    if (signedDistance < -margin) return point;
    return point - normal * (signedDistance + margin);
  }

  double _rayWallHit(double ox, double oy, double dx, double dy) {
    final double ex = wallEnd.x - wallStart.x;
    final double ey = wallEnd.y - wallStart.y;
    final double denominator = dx * ey - dy * ex;
    if (denominator.abs() < 1e-12) return -1;
    final double wx = wallStart.x - ox;
    final double wy = wallStart.y - oy;
    final double s = (wx * ey - wy * ex) / denominator;
    final double u = (wx * dy - wy * dx) / denominator;
    if (s < 0 || u < 0 || u > 1) return -1;
    return s;
  }

  double? rayWallDistance(Vec2 origin, Vec2 direction) {
    final double s = _rayWallHit(origin.x, origin.y, direction.x, direction.y);
    return s < 0 ? null : s;
  }

  bool isInFrontXY(double x, double y, {double margin = 0}) =>
      (x - pivot.x) * normal.x + (y - pivot.y) * normal.y < -margin;

  bool incidentReachesXY(double x, double y) {
    final double dx = x - source.x;
    final double dy = y - source.y;
    final double length = math.sqrt(dx * dx + dy * dy);
    if (length == 0) return true;
    final double hit = _rayWallHit(source.x, source.y, dx / length, dy / length);
    return hit < 0 || hit >= length;
  }

  bool reflectedReachesXY(double x, double y) {
    if (!isInFrontXY(x, y)) return false;
    final double dx = x - imageSource.x;
    final double dy = y - imageSource.y;
    final double length = math.sqrt(dx * dx + dy * dy);
    if (length == 0) return false;
    final double hit = _rayWallHit(imageSource.x, imageSource.y, dx / length, dy / length);
    return hit >= 0 && hit <= length;
  }

  bool incidentReaches(Vec2 point) => incidentReachesXY(point.x, point.y);

  bool reflectedReaches(Vec2 point) => reflectedReachesXY(point.x, point.y);

  SpecularPath? specularPathTo(Vec2 receiver) {
    if (!isInFront(receiver)) return null;
    final Vec2 image = imageSource;
    final Vec2 span = receiver - image;
    final double denominator = span.dot(normal);
    if (denominator.abs() < 1e-12) return null;
    final double t = (pivot - image).dot(normal) / denominator;
    if (t < 0 || t > 1) return null;
    final Vec2 hit = image + span * t;
    if (((hit - pivot).dot(tangent)).abs() > wallHalfLength) return null;

    final Vec2 toSource = source - hit;
    final Vec2 toReceiver = receiver - hit;
    final Vec2 inward = -normal;
    return SpecularPath(
      hitPoint: hit,
      incidenceAngle: toSource.angleTo(inward),
      reflectionAngle: toReceiver.angleTo(inward),
      incidentLength: toSource.length,
      reflectedLength: toReceiver.length,
      directLength: receiver.distanceTo(source),
    );
  }

  double pulseRadius({
    required double now,
    required double startedAt,
    double speed = WaveCalculator.soundSpeed,
  }) => speed * (now - startedAt);

  double pulseExitRadius(Bounds2 bounds) =>
      math.max(bounds.farthestCornerDistance(source), bounds.farthestCornerDistance(imageSource));
}
