import 'dart:math' as math;

class Vec2 {
  const Vec2(this.x, this.y);

  static const Vec2 zero = Vec2(0, 0);

  final double x;
  final double y;

  Vec2 operator +(Vec2 other) => Vec2(x + other.x, y + other.y);
  Vec2 operator -(Vec2 other) => Vec2(x - other.x, y - other.y);
  Vec2 operator *(double scalar) => Vec2(x * scalar, y * scalar);
  Vec2 operator -() => Vec2(-x, -y);

  double dot(Vec2 other) => x * other.x + y * other.y;
  double cross(Vec2 other) => x * other.y - y * other.x;

  double get length => math.sqrt(x * x + y * y);

  double distanceTo(Vec2 other) => (this - other).length;

  Vec2 normalized() {
    final double l = length;
    if (l == 0) throw StateError('Vektor nol tidak dapat dinormalkan.');
    return Vec2(x / l, y / l);
  }

  double angleTo(Vec2 other) {
    final double denom = length * other.length;
    if (denom == 0) throw StateError('Sudut tidak terdefinisi untuk vektor nol.');
    return math.acos((dot(other) / denom).clamp(-1.0, 1.0));
  }

  @override
  bool operator ==(Object other) => other is Vec2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vec2($x, $y)';
}
