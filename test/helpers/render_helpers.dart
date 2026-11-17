import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Rgb = ({int r, int g, int b});

class Pixels {
  Pixels(this.width, this.height, this.data);

  final int width;
  final int height;
  final ByteData data;

  Rgb at(ui.Offset p) {
    final int x = p.dx.round().clamp(0, width - 1);
    final int y = p.dy.round().clamp(0, height - 1);
    final int index = (y * width + x) * 4;
    return (r: data.getUint8(index), g: data.getUint8(index + 1), b: data.getUint8(index + 2));
  }

  int count(ui.Rect region, bool Function(Rgb color) test) {
    int total = 0;
    for (int y = region.top.floor(); y < region.bottom.ceil(); y++) {
      for (int x = region.left.floor(); x < region.right.ceil(); x++) {
        if (x < 0 || y < 0 || x >= width || y >= height) continue;
        if (test(at(ui.Offset(x.toDouble(), y.toDouble())))) total++;
      }
    }
    return total;
  }

  int? topmost(ui.Rect region, bool Function(Rgb color) test) {
    for (int y = region.top.floor(); y < region.bottom.ceil(); y++) {
      for (int x = region.left.floor(); x < region.right.ceil(); x++) {
        if (test(at(ui.Offset(x.toDouble(), y.toDouble())))) return y;
      }
    }
    return null;
  }
}

Future<Pixels> renderPainter(WidgetTester tester, CustomPainter painter, ui.Size size) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), size);
  final ui.Picture picture = recorder.endRecording();
  final int width = size.width.round();
  final int height = size.height.round();
  final ui.Image? image = await tester.runAsync(() => picture.toImage(width, height));
  final ByteData? data = await tester.runAsync<ByteData?>(
    () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  return Pixels(width, height, data!);
}

int saturation(Rgb c) => math.max(c.r, math.max(c.g, c.b)) - math.min(c.r, math.min(c.g, c.b));

int blueness(Rgb c) => c.b - c.r;

bool isBlue(Rgb c) => blueness(c) > 130;

bool isOrange(Rgb c) => c.r - c.b > 40 && c.r > 190;
