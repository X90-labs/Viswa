import '../physics/vec2.dart';

class Bounds2 {
  const Bounds2(this.minX, this.maxX, this.minY, this.maxY);

  final double minX;
  final double maxX;
  final double minY;
  final double maxY;

  double get width => maxX - minX;
  double get height => maxY - minY;

  bool contains(Vec2 p) => containsXY(p.x, p.y);

  bool containsXY(double x, double y) => x >= minX && x <= maxX && y >= minY && y <= maxY;

  Vec2 clampPoint(Vec2 p) => Vec2(
    p.x < minX ? minX : (p.x > maxX ? maxX : p.x),
    p.y < minY ? minY : (p.y > maxY ? maxY : p.y),
  );

  double farthestCornerDistance(Vec2 origin) {
    double farthest = 0;
    for (final double x in <double>[minX, maxX]) {
      for (final double y in <double>[minY, maxY]) {
        final double d = origin.distanceTo(Vec2(x, y));
        if (d > farthest) farthest = d;
      }
    }
    return farthest;
  }
}

abstract final class LabWorld {
  static const double axisLength = 4.0;
  static const double tubeLength = 4.0;
  static const double scopePeriods = 3;
  static const double baseSlowdown = 1000;
  static const double observationX = 1.0;
  static const double wallHalfLength = 1.8;
  static const double wallReceiverMargin = 0.1;

  static const Bounds2 twoSources = Bounds2(-2.5, 2.5, -2.0, 2.0);
  static const Bounds2 reflection = Bounds2(-0.5, 4.0, -2.0, 2.0);
  static const Vec2 reflectionSource = Vec2(0, 0);
}
