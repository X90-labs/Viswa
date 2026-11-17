import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_text.dart';
import '../../../core/design/sim_colors.dart';

final TextStyle canvasLabelStyle = AppText.caption.copyWith(color: AppColors.textPrimary);

final TextStyle canvasLabelBold = canvasLabelStyle.copyWith(fontWeight: FontWeight.w700);

void paintLabel(
  ui.Canvas canvas,
  String text,
  ui.Offset anchor, {
  TextStyle? style,
  Alignment alignment = Alignment.center,
  bool backdrop = true,
}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style ?? canvasLabelStyle),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final ui.Offset topLeft =
      anchor -
      ui.Offset(painter.width * (alignment.x + 1) / 2, painter.height * (alignment.y + 1) / 2);
  if (backdrop) {
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius((topLeft & painter.size).inflate(2), const ui.Radius.circular(4)),
      ui.Paint()..color = SimColors.labelBackdrop,
    );
  }
  painter.paint(canvas, topLeft);
  painter.dispose();
}

ui.Size measureLabel(String text, {TextStyle? style}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style ?? canvasLabelStyle),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final ui.Size size = painter.size;
  painter.dispose();
  return size;
}

ui.Path dashPath(ui.Path source, {double dash = 6, double gap = 4}) {
  final ui.Path result = ui.Path();
  for (final ui.PathMetric metric in source.computeMetrics()) {
    double distance = 0;
    while (distance < metric.length) {
      final double end = math.min(distance + dash, metric.length);
      result.addPath(metric.extractPath(distance, end), ui.Offset.zero);
      distance += dash + gap;
    }
  }
  return result;
}

void paintDiamond(
  ui.Canvas canvas,
  ui.Offset center,
  double radius, {
  required ui.Color fill,
  ui.Color outline = AppColors.white,
}) {
  final ui.Path path = ui.Path()
    ..moveTo(center.dx, center.dy - radius)
    ..lineTo(center.dx + radius, center.dy)
    ..lineTo(center.dx, center.dy + radius)
    ..lineTo(center.dx - radius, center.dy)
    ..close();
  canvas.drawPath(
    path,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = ui.StrokeJoin.round
      ..color = outline,
  );
  canvas.drawPath(path, ui.Paint()..color = fill);
}

void paintCross(
  ui.Canvas canvas,
  ui.Offset center,
  double radius, {
  required ui.Color color,
  double width = 2,
}) {
  final ui.Paint halo = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round
    ..strokeWidth = width + 2.5
    ..color = AppColors.white;
  final ui.Paint stroke = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round
    ..strokeWidth = width
    ..color = color;
  for (final ui.Paint paint in <ui.Paint>[halo, stroke]) {
    canvas.drawLine(
      center + ui.Offset(-radius, -radius),
      center + ui.Offset(radius, radius),
      paint,
    );
    canvas.drawLine(
      center + ui.Offset(-radius, radius),
      center + ui.Offset(radius, -radius),
      paint,
    );
  }
}

void paintDot(
  ui.Canvas canvas,
  ui.Offset center,
  double radius, {
  required ui.Color fill,
  ui.Color outline = AppColors.white,
}) {
  canvas.drawCircle(center, radius + 1.5, ui.Paint()..color = outline);
  canvas.drawCircle(center, radius, ui.Paint()..color = fill);
}

void paintSquare(
  ui.Canvas canvas,
  ui.Offset center,
  double radius, {
  required ui.Color fill,
  ui.Color outline = AppColors.white,
}) {
  final ui.Rect rect = ui.Rect.fromCenter(center: center, width: radius * 2, height: radius * 2);
  canvas.drawRect(rect.inflate(1.5), ui.Paint()..color = outline);
  canvas.drawRect(rect, ui.Paint()..color = fill);
}

void paintSpeaker(
  ui.Canvas canvas,
  ui.Offset center,
  double size, {
  ui.Color color = AppColors.deep,
}) {
  final ui.Paint fill = ui.Paint()..color = color;
  final double x = center.dx - size * 0.45;
  final double y = center.dy;
  final ui.Path body = ui.Path()
    ..moveTo(x, y - size * 0.2)
    ..lineTo(x + size * 0.3, y - size * 0.2)
    ..lineTo(x + size * 0.7, y - size * 0.5)
    ..lineTo(x + size * 0.7, y + size * 0.5)
    ..lineTo(x + size * 0.3, y + size * 0.2)
    ..lineTo(x, y + size * 0.2)
    ..close();
  canvas.drawPath(body, fill);
  final ui.Paint arcs = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round
    ..strokeWidth = 2
    ..color = color;
  for (final double r in <double>[0.32, 0.55]) {
    canvas.drawArc(
      ui.Rect.fromCircle(center: ui.Offset(x + size * 0.7, y), radius: size * r),
      -0.9,
      1.8,
      false,
      arcs,
    );
  }
}

void paintArrowHead(
  ui.Canvas canvas,
  ui.Offset tip,
  ui.Offset direction,
  double size,
  ui.Paint paint,
) {
  final double length = direction.distance;
  if (length == 0) return;
  final ui.Offset unit = direction / length;
  final ui.Offset normal = ui.Offset(-unit.dy, unit.dx);
  final ui.Path head = ui.Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(
      tip.dx - unit.dx * size + normal.dx * size * 0.5,
      tip.dy - unit.dy * size + normal.dy * size * 0.5,
    )
    ..lineTo(
      tip.dx - unit.dx * size - normal.dx * size * 0.5,
      tip.dy - unit.dy * size - normal.dy * size * 0.5,
    )
    ..close();
  canvas.drawPath(head, ui.Paint()..color = paint.color);
}

class LegendItem {
  const LegendItem(this.label, this.paintMark);

  final String label;
  final void Function(ui.Canvas canvas, ui.Offset center) paintMark;
}

const double _legendMark = 16;
const double _legendGap = 8;
const double _legendPad = 6;

const double _legendRowGap = 4;

ui.Size measureLegend(List<LegendItem> items, {bool stacked = false}) {
  double width = 0;
  double height = 0;
  for (final LegendItem item in items) {
    final ui.Size size = measureLabel(item.label);
    final double itemWidth = _legendMark + 4 + size.width;
    if (stacked) {
      width = math.max(width, itemWidth);
      height += size.height + _legendRowGap;
    } else {
      width += itemWidth + _legendGap;
      height = math.max(height, size.height);
    }
  }
  if (items.isNotEmpty) {
    if (stacked) {
      height -= _legendRowGap;
    } else {
      width -= _legendGap;
    }
  }
  return ui.Size(width + _legendPad * 2, height + _legendPad * 2);
}

ui.Rect paintLegend(
  ui.Canvas canvas,
  ui.Offset bottomLeft,
  List<LegendItem> items, {
  bool stacked = false,
}) {
  final ui.Size total = measureLegend(items, stacked: stacked);
  final ui.Rect box = ui.Rect.fromLTWH(
    bottomLeft.dx,
    bottomLeft.dy - total.height,
    total.width,
    total.height,
  );
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(box, const ui.Radius.circular(8)),
    ui.Paint()..color = SimColors.labelBackdrop,
  );
  double x = box.left + _legendPad;
  double y = box.top + _legendPad;
  for (final LegendItem item in items) {
    final ui.Size size = measureLabel(item.label);
    final double centerY = stacked ? y + size.height / 2 : box.center.dy;
    item.paintMark(canvas, ui.Offset(x + _legendMark / 2, centerY));
    paintLabel(
      canvas,
      item.label,
      ui.Offset(x + _legendMark + 4, centerY),
      alignment: Alignment.centerLeft,
      backdrop: false,
    );
    if (stacked) {
      y += size.height + _legendRowGap;
    } else {
      x += _legendMark + 4 + size.width + _legendGap;
    }
  }
  return box;
}
