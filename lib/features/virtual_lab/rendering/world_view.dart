import 'dart:math' as math;
import 'dart:ui';

import '../domain/lab_world.dart';
import '../physics/vec2.dart';

class WorldView {
  WorldView._(this.bounds, this.area, this.scale);

  factory WorldView.fit(Bounds2 bounds, Rect available) {
    final double scale = math.min(available.width / bounds.width, available.height / bounds.height);
    final double width = bounds.width * scale;
    final double height = bounds.height * scale;
    final Rect area = Rect.fromLTWH(
      available.left + (available.width - width) / 2,
      available.top + (available.height - height) / 2,
      width,
      height,
    );
    return WorldView._(bounds, area, scale);
  }

  final Bounds2 bounds;
  final Rect area;
  final double scale;

  double pixelX(double x) => area.left + (x - bounds.minX) * scale;

  double pixelY(double y) => area.bottom - (y - bounds.minY) * scale;

  Offset toPixel(Vec2 p) => Offset(pixelX(p.x), pixelY(p.y));

  Vec2 toWorld(Offset pixel) => Vec2(
    bounds.minX + (pixel.dx - area.left) / scale,
    bounds.minY + (area.bottom - pixel.dy) / scale,
  );

  double metersToPixels(double meters) => meters * scale;
}
