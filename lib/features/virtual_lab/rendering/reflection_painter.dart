import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';
import '../../../core/format/number_format.dart';
import '../domain/lab_params.dart';
import '../domain/lab_world.dart';
import '../engine/simulation_clock.dart';
import '../physics/reflection_model.dart';
import '../physics/vec2.dart';
import '../physics/wave_calculator.dart';
import 'paint_utils.dart';
import 'world_view.dart';

class ReflectionPainter extends CustomPainter {
  ReflectionPainter({required this.params, required this.pulses, required this.clock})
    : super(repaint: clock);

  static const double edgeInset = 8;

  final ReflectionParams params;
  final List<double> pulses;
  final SimulationClock clock;

  late final ReflectionGeometry _geometry = params.geometry;

  ({Offset anchor, bool stacked}) legendPlacement(WorldView view, List<LegendItem> items) {
    final Offset a = view.toPixel(_geometry.wallStart);
    final Offset b = view.toPixel(_geometry.wallEnd);
    final double bottom = view.area.bottom - 8;
    bool clear(Offset bottomLeft, Size legend) {
      final Rect box = (Offset(bottomLeft.dx, bottomLeft.dy - legend.height) & legend).inflate(6);
      for (int i = 0; i <= 40; i++) {
        if (box.contains(Offset.lerp(a, b, i / 40)!)) return false;
      }
      return true;
    }

    for (final bool stacked in <bool>[false, true]) {
      final Size legend = measureLegend(items, stacked: stacked);
      for (final Offset candidate in <Offset>[
        Offset(view.area.left + 8, bottom),
        Offset(view.area.right - 8 - legend.width, bottom),
      ]) {
        if (clear(candidate, legend)) return (anchor: candidate, stacked: stacked);
      }
    }
    return (anchor: Offset(view.area.left + 8, bottom), stacked: false);
  }

  late final SpecularPath? _specular = _geometry.specularPathTo(params.receiver);
  late final double _lambda = WaveCalculator.wavelength(frequency: params.frequency);
  late final double _coefficient = params.reflectionCoefficient / 100;

  static WorldView viewFor(Size size) =>
      WorldView.fit(LabWorld.reflection, (Offset.zero & size).deflate(edgeInset));

  void _strokeArc(
    Canvas canvas,
    WorldView view,
    Vec2 center,
    double radius,
    bool Function(double x, double y) visible,
    Paint paint, {
    bool dashed = false,
  }) {
    final double radiusPx = view.metersToPixels(radius);
    final int samples = math.max(36, math.min(160, (radiusPx / 2.5).round()));
    final Path path = Path();
    bool open = false;
    for (int i = 0; i <= samples; i++) {
      final double angle = 2 * math.pi * i / samples;
      final double x = center.x + radius * math.cos(angle);
      final double y = center.y + radius * math.sin(angle);
      if (LabWorld.reflection.containsXY(x, y) && visible(x, y)) {
        final double px = view.pixelX(x);
        final double py = view.pixelY(y);
        if (open) {
          path.lineTo(px, py);
        } else {
          path.moveTo(px, py);
          open = true;
        }
      } else {
        open = false;
      }
    }
    canvas.drawPath(dashed ? dashPath(path, dash: 7, gap: 5) : path, paint);
  }

  Paint _incidentPaint({double width = 1.6, double alpha = 1}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = SimColors.incident.withValues(alpha: alpha);

  Paint _reflectedPaint({double width = 1.6, double alpha = 1}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = SimColors.reflected.withValues(alpha: alpha * (0.2 + 0.8 * _coefficient));

  void _paintContinuous(Canvas canvas, WorldView view, double t) {
    const double v = WaveCalculator.soundSpeed;
    final double front = v * t;
    final double maxRadius = _geometry.pulseExitRadius(LabWorld.reflection);
    final double first = (v * t + _lambda / 4) % _lambda;
    final Paint incident = _incidentPaint();
    final Paint reflected = _reflectedPaint();
    for (double r = first; r <= math.min(front, maxRadius); r += _lambda) {
      if (r < 0.02) continue;
      _strokeArc(canvas, view, LabWorld.reflectionSource, r, _geometry.incidentReachesXY, incident);
      if (_coefficient > 0) {
        _strokeArc(
          canvas,
          view,
          _geometry.imageSource,
          r,
          _geometry.reflectedReachesXY,
          reflected,
          dashed: true,
        );
      }
    }
  }

  void _paintPulses(Canvas canvas, WorldView view, double t) {
    final double maxRadius = _geometry.pulseExitRadius(LabWorld.reflection);
    for (final double start in pulses) {
      final double r = _geometry.pulseRadius(now: t, startedAt: start);
      if (r <= 0.02 || r > maxRadius) continue;
      _strokeArc(
        canvas,
        view,
        LabWorld.reflectionSource,
        r,
        _geometry.incidentReachesXY,
        _incidentPaint(width: 9, alpha: 0.25),
      );
      _strokeArc(
        canvas,
        view,
        LabWorld.reflectionSource,
        r,
        _geometry.incidentReachesXY,
        _incidentPaint(width: 3.5),
      );
      if (_coefficient > 0) {
        _strokeArc(
          canvas,
          view,
          _geometry.imageSource,
          r,
          _geometry.reflectedReachesXY,
          _reflectedPaint(width: 9, alpha: 0.25),
        );
        _strokeArc(
          canvas,
          view,
          _geometry.imageSource,
          r,
          _geometry.reflectedReachesXY,
          _reflectedPaint(width: 3.5),
          dashed: true,
        );
      }
    }
  }

  void _paintWall(Canvas canvas, WorldView view) {
    final Offset a = view.toPixel(_geometry.wallStart);
    final Offset b = view.toPixel(_geometry.wallEnd);
    final Vec2 n = _geometry.normal;
    final Vec2 tangent = _geometry.tangent;
    final Paint hatch = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = SimColors.boundary;
    for (double s = -_geometry.wallHalfLength; s <= _geometry.wallHalfLength + 1e-9; s += 0.14) {
      final Vec2 base = _geometry.pivot + tangent * s;
      final Vec2 tip = base + n * 0.14 + tangent * 0.07;
      canvas.drawLine(view.toPixel(base), view.toPixel(tip), hatch);
    }
    canvas.drawLine(
      a,
      b,
      Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = SimColors.boundary,
    );
  }

  double _wrapAngle(double angle) {
    double wrapped = angle % (2 * math.pi);
    if (wrapped > math.pi) wrapped -= 2 * math.pi;
    return wrapped;
  }

  void _paintAngle(
    Canvas canvas,
    WorldView view,
    Vec2 center,
    double radiusMeters,
    double from,
    double to,
    String? label,
    Color color,
  ) {
    final double sweep = _wrapAngle(to - from);
    final Offset c = view.toPixel(center);
    final double radiusPx = view.metersToPixels(radiusMeters);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: radiusPx),
      -from,
      -sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    if (label == null) return;
    final double mid = from + sweep / 2;
    final Vec2 labelAt = center + Vec2(math.cos(mid), math.sin(mid)) * (radiusMeters + 0.3);
    paintLabel(canvas, label, view.toPixel(labelAt), style: canvasLabelBold);
  }

  List<String> _paintGeometry(Canvas canvas, WorldView view, {required bool labelsInside}) {
    final SpecularPath? path = _specular;
    final Vec2 anchor = path?.hitPoint ?? _geometry.pivot;
    final Vec2 n = _geometry.normal;

    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(view.pixelX((anchor - n * 1.1).x), view.pixelY((anchor - n * 1.1).y))
          ..lineTo(view.pixelX((anchor + n * 0.45).x), view.pixelY((anchor + n * 0.45).y)),
        dash: 5,
        gap: 4,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = SimColors.axis,
    );
    final Size normalSize = measureLabel('normal', style: canvasLabelStyle);
    final Offset behind =
        view.toPixel(anchor + n * 0.45) + Offset(n.x, -n.y) * (normalSize.width / 2 + 6);
    final Rect behindRect = Rect.fromCenter(
      center: behind,
      width: normalSize.width + 4,
      height: normalSize.height + 4,
    );
    paintLabel(
      canvas,
      'normal',
      view.area.contains(behindRect.topLeft) && view.area.contains(behindRect.bottomRight)
          ? behind
          : view.toPixel(anchor - n * 1.18),
      style: canvasLabelStyle,
    );

    if (path == null) return const <String>[];
    final Vec2 source = LabWorld.reflectionSource;
    final Paint incidentLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = SimColors.incident;
    final Paint reflectedLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = SimColors.reflected;
    final Offset s = view.toPixel(source);
    final Offset h = view.toPixel(path.hitPoint);
    final Offset r = view.toPixel(params.receiver);
    canvas.drawLine(s, h, incidentLine);
    paintArrowHead(canvas, h, h - s, 9, incidentLine);
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(h.dx, h.dy)
          ..lineTo(r.dx, r.dy),
        dash: 7,
        gap: 5,
      ),
      reflectedLine,
    );
    paintArrowHead(canvas, r, r - h, 9, reflectedLine);

    final Vec2 inward = -n;
    final double normalAngle = math.atan2(inward.y, inward.x);
    final Vec2 toSource = source - path.hitPoint;
    final Vec2 toReceiver = params.receiver - path.hitPoint;
    final String incident = 'θᵢ = ${formatFixed(path.incidenceAngle * 180 / math.pi, 1)}°';
    final String reflected = 'θᵣ = ${formatFixed(path.reflectionAngle * 180 / math.pi, 1)}°';
    _paintAngle(
      canvas,
      view,
      path.hitPoint,
      0.5,
      normalAngle,
      math.atan2(toSource.y, toSource.x),
      labelsInside ? incident : null,
      SimColors.incident,
    );
    _paintAngle(
      canvas,
      view,
      path.hitPoint,
      0.5,
      normalAngle,
      math.atan2(toReceiver.y, toReceiver.x),
      labelsInside ? reflected : null,
      SimColors.reflected,
    );
    return <String>[incident, reflected];
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = SimColors.canvas);
    final WorldView view = viewFor(size);
    final double t = clock.physicalSeconds;
    final double barPx = view.metersToPixels(1);
    final double rightRoom = size.width - view.area.right - 8;
    final double angleWidth = measureLabel('θᵣ = 90,0°', style: canvasLabelBold).width;
    final bool outside = rightRoom >= math.max(angleWidth, barPx) + 16;

    canvas.save();
    canvas.clipRect(view.area);
    final Paint grid = Paint()
      ..color = SimColors.grid
      ..strokeWidth = 1;
    for (double x = LabWorld.reflection.minX; x <= LabWorld.reflection.maxX + 1e-9; x += 0.5) {
      canvas.drawLine(
        Offset(view.pixelX(x), view.area.top),
        Offset(view.pixelX(x), view.area.bottom),
        grid,
      );
    }
    for (double y = LabWorld.reflection.minY; y <= LabWorld.reflection.maxY + 1e-9; y += 0.5) {
      canvas.drawLine(
        Offset(view.area.left, view.pixelY(y)),
        Offset(view.area.right, view.pixelY(y)),
        grid,
      );
    }
    if (params.mode == ReflectionWaveMode.continuous) {
      _paintContinuous(canvas, view, t);
    } else {
      _paintPulses(canvas, view, t);
    }
    _paintWall(canvas, view);
    final List<String> angles = _paintGeometry(canvas, view, labelsInside: !outside);
    canvas.restore();

    canvas.drawRect(
      view.area,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.border
        ..strokeWidth = 1,
    );

    final Offset source = view.toPixel(LabWorld.reflectionSource);
    paintSpeaker(canvas, source + const Offset(-4, 0), 24);
    paintLabel(
      canvas,
      'Sumber',
      source + const Offset(0, 22),
      alignment: Alignment.topCenter,
      style: canvasLabelBold,
    );
    final Offset receiver = view.toPixel(params.receiver);
    paintDiamond(canvas, receiver, 8, fill: SimColors.marker);
    paintLabel(
      canvas,
      'Penerima',
      receiver + const Offset(0, 12),
      alignment: Alignment.topCenter,
      style: canvasLabelBold,
    );

    final double right = outside ? view.area.right + 12 + barPx : view.area.right - 10;
    final double y = outside ? view.area.top + 6 : view.area.top + 14;
    final Paint bar = Paint()
      ..color = SimColors.axis
      ..strokeWidth = 2;
    canvas.drawLine(Offset(right - barPx, y), Offset(right, y), bar);
    canvas.drawLine(Offset(right - barPx, y - 4), Offset(right - barPx, y + 4), bar);
    canvas.drawLine(Offset(right, y - 4), Offset(right, y + 4), bar);
    if (outside) {
      paintLabel(
        canvas,
        '1 m',
        Offset(right - barPx / 2, y + 8),
        alignment: Alignment.topCenter,
        backdrop: false,
      );
      for (int i = 0; i < angles.length; i++) {
        paintLabel(
          canvas,
          angles[i],
          Offset(view.area.right + 12, view.area.top + 48 + i * 22),
          alignment: Alignment.centerLeft,
          style: canvasLabelBold,
          backdrop: false,
        );
      }
    } else {
      paintLabel(canvas, '1 m', Offset(right - barPx - 6, y), alignment: Alignment.centerRight);
    }

    final List<LegendItem> legend = <LegendItem>[
      LegendItem('Datang', (Canvas c, Offset o) {
        c.drawLine(o + const Offset(-8, 0), o + const Offset(8, 0), _incidentPaint(width: 2.2));
      }),
      LegendItem('Pantul', (Canvas c, Offset o) {
        c.drawPath(
          dashPath(
            Path()
              ..moveTo(o.dx - 8, o.dy)
              ..lineTo(o.dx + 8, o.dy),
            dash: 4,
            gap: 3,
          ),
          _reflectedPaint(width: 2.2),
        );
      }),
    ];
    final ({Offset anchor, bool stacked}) placement = legendPlacement(view, legend);
    paintLegend(canvas, placement.anchor, legend, stacked: placement.stacked);

    if (_specular == null) {
      paintLabel(
        canvas,
        'Tidak ada pantulan spekular ke penerima',
        Offset(view.area.center.dx, view.area.bottom - 48),
        style: canvasLabelBold,
      );
    }
  }

  @override
  bool shouldRepaint(ReflectionPainter oldDelegate) =>
      oldDelegate.params != params ||
      oldDelegate.clock != clock ||
      !_sameList(oldDelegate.pulses, pulses);

  bool _sameList(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
