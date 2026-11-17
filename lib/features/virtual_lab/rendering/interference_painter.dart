import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';
import '../../../core/format/number_format.dart';
import '../domain/lab_params.dart';
import '../domain/lab_world.dart';
import '../engine/simulation_clock.dart';
import '../physics/interference_model.dart';
import '../physics/vec2.dart';
import 'paint_utils.dart';
import 'sim_palette.dart';
import 'world_view.dart';

class FieldMesh {
  FieldMesh(this.view, this.columns, this.rows) {
    final int vertexColumns = columns + 1;
    final int vertexRows = rows + 1;
    vertexCount = vertexColumns * vertexRows;
    worldX = Float64List(vertexCount);
    worldY = Float64List(vertexCount);
    positions = Float32List(vertexCount * 2);
    final Bounds2 bounds = view.bounds;
    for (int r = 0; r < vertexRows; r++) {
      for (int c = 0; c < vertexColumns; c++) {
        final int i = r * vertexColumns + c;
        final double x = bounds.minX + bounds.width * c / columns;
        final double y = bounds.maxY - bounds.height * r / rows;
        worldX[i] = x;
        worldY[i] = y;
        positions[i * 2] = view.pixelX(x);
        positions[i * 2 + 1] = view.pixelY(y);
      }
    }
    indices = Uint16List(columns * rows * 6);
    int k = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < columns; c++) {
        final int i0 = r * vertexColumns + c;
        final int i1 = i0 + 1;
        final int i2 = i0 + vertexColumns;
        final int i3 = i2 + 1;
        indices[k++] = i0;
        indices[k++] = i1;
        indices[k++] = i2;
        indices[k++] = i1;
        indices[k++] = i3;
        indices[k++] = i2;
      }
    }
  }

  final WorldView view;
  final int columns;
  final int rows;
  late final int vertexCount;
  late final Float64List worldX;
  late final Float64List worldY;
  late final Float32List positions;
  late final Uint16List indices;

  bool matches(WorldView other, int cols) => other.area == view.area && cols == columns;
}

class NodalOverlay {
  NodalOverlay({
    required this.constructive,
    required this.destructive,
    required this.constructiveMarks,
    required this.destructiveMarks,
  });

  final ui.Path constructive;
  final ui.Path destructive;
  final List<Offset> constructiveMarks;
  final List<Offset> destructiveMarks;
}

class InterferencePainter extends CustomPainter {
  InterferencePainter({required this.params, required this.clock}) : super(repaint: clock);

  static const double referenceAmplitude = 2.0;
  static const double edgeInset = 8;

  final TwoSourcesParams params;
  final SimulationClock clock;

  late final InterferenceModel _model = params.model;

  FieldMesh? _mesh;
  NodalOverlay? _overlay;
  Rect? _overlayArea;

  static WorldView viewFor(Size size) =>
      WorldView.fit(LabWorld.twoSources, (Offset.zero & size).deflate(edgeInset));

  int _columnsFor(WorldView view) {
    final double lambdaMin = math.min(
      _model.wavelengthOf(_model.first),
      _model.wavelengthOf(_model.second),
    );
    return (6 * LabWorld.twoSources.width / lambdaMin).ceil().clamp(120, 200);
  }

  FieldMesh _meshFor(WorldView view) {
    final int columns = _columnsFor(view);
    final FieldMesh? cached = _mesh;
    if (cached != null && cached.matches(view, columns)) return cached;
    final int rows = (columns * LabWorld.twoSources.height / LabWorld.twoSources.width).round();
    return _mesh = FieldMesh(view, columns, rows);
  }

  void _paintField(Canvas canvas, WorldView view) {
    final FieldMesh mesh = _meshFor(view);
    final double t = clock.physicalSeconds;
    final Int32List colors = Int32List(mesh.vertexCount);
    for (int i = 0; i < mesh.vertexCount; i++) {
      final double p = _model.fieldAtXY(mesh.worldX[i], mesh.worldY[i], t);
      colors[i] = DivergingLut.argb(p / referenceAmplitude);
    }
    final ui.Vertices vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      mesh.positions,
      colors: colors,
      indices: mesh.indices,
    );
    canvas.drawVertices(vertices, BlendMode.src, Paint());
    vertices.dispose();
  }

  NodalOverlay _overlayFor(WorldView view) {
    final NodalOverlay? cached = _overlay;
    if (cached != null && _overlayArea == view.area) return cached;
    final double extent = LabWorld.twoSources.height / 2 * 1.2;
    final ui.Path constructive = ui.Path();
    final ui.Path destructive = ui.Path();
    final List<Offset> constructiveMarks = <Offset>[];
    final List<Offset> destructiveMarks = <Offset>[];

    void collect(List<NodalCurve> curves, ui.Path path, List<Offset> marks) {
      for (final NodalCurve curve in curves) {
        bool open = false;
        for (int i = 0; i < curve.points.length; i++) {
          final Vec2 p = curve.points[i];
          if (!LabWorld.twoSources.contains(p)) {
            open = false;
            continue;
          }
          final Offset o = view.toPixel(p);
          if (!open) {
            path.moveTo(o.dx, o.dy);
            open = true;
          } else {
            path.lineTo(o.dx, o.dy);
          }
          if (i % 14 == 7) marks.add(o);
        }
      }
    }

    collect(
      _model.nodalCurves(destructive: false, extent: extent),
      constructive,
      constructiveMarks,
    );
    collect(_model.nodalCurves(destructive: true, extent: extent), destructive, destructiveMarks);
    _overlayArea = view.area;
    return _overlay = NodalOverlay(
      constructive: constructive,
      destructive: dashPath(destructive, dash: 7, gap: 5),
      constructiveMarks: constructiveMarks,
      destructiveMarks: destructiveMarks,
    );
  }

  void _paintNodalLines(Canvas canvas, WorldView view) {
    final NodalOverlay overlay = _overlayFor(view);
    final Paint halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.white.withValues(alpha: 0.85);
    canvas.drawPath(overlay.constructive, halo);
    canvas.drawPath(overlay.destructive, halo);
    canvas.drawPath(
      overlay.constructive,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..color = SimColors.constructive,
    );
    canvas.drawPath(
      overlay.destructive,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..color = SimColors.destructive,
    );
    for (final Offset o in overlay.constructiveMarks) {
      paintDot(canvas, o, 3.2, fill: SimColors.constructive);
    }
    for (final Offset o in overlay.destructiveMarks) {
      paintCross(canvas, o, 3.6, color: SimColors.destructive);
    }
  }

  void _paintScaleAndLegend(Canvas canvas, Size size, WorldView view, bool nodal) {
    final Rect area = view.area;
    final double leftRoom = area.left - 8;
    final double rightRoom = size.width - area.right - 8;
    final double barPx = view.metersToPixels(1);
    final Paint bar = Paint()
      ..color = SimColors.axis
      ..strokeWidth = 2;
    final bool barOutside = rightRoom >= barPx + 24;
    final double y = barOutside ? area.top + 6 : area.top + 14;
    final double right = barOutside ? area.right + 12 + barPx : area.right - 10;
    canvas.drawLine(Offset(right - barPx, y), Offset(right, y), bar);
    canvas.drawLine(Offset(right - barPx, y - 4), Offset(right - barPx, y + 4), bar);
    canvas.drawLine(Offset(right, y - 4), Offset(right, y + 4), bar);
    if (barOutside) {
      paintLabel(
        canvas,
        '1 m',
        Offset(right - barPx / 2, y + 8),
        alignment: Alignment.topCenter,
        backdrop: false,
      );
    } else {
      paintLabel(canvas, '1 m', Offset(right - barPx - 6, y), alignment: Alignment.centerRight);
    }

    final List<LegendItem> items = <LegendItem>[
      if (nodal) ...<LegendItem>[
        LegendItem(
          'Konstruktif',
          (Canvas c, Offset o) => paintDot(c, o, 4, fill: SimColors.constructive),
        ),
        LegendItem(
          'Destruktif',
          (Canvas c, Offset o) => paintCross(c, o, 4, color: SimColors.destructive),
        ),
      ],
    ];
    Rect? legend;
    if (items.isNotEmpty) {
      final Size legendSize = measureLegend(items);
      final bool legendOutside = leftRoom >= legendSize.width + 8;
      legend = paintLegend(
        canvas,
        legendOutside
            ? Offset(area.left - 8 - legendSize.width, area.bottom)
            : Offset(area.left + 8, area.bottom - 8),
        items,
      );
      if (legendOutside) legend = null;
    }

    const double gradientWidth = 84;
    const double gradientHeight = 9;
    final bool gradientOutside = rightRoom >= gradientWidth + 40;
    final double gradientLeft = gradientOutside ? area.right + 24 : area.right - 12 - gradientWidth;
    final bool crowded = !gradientOutside && legend != null && legend.right + 8 > gradientLeft - 18;
    final double gradientTop = crowded ? legend.top - 8 - gradientHeight : area.bottom - 26;
    final Rect gradientRect = Rect.fromLTWH(
      gradientLeft,
      gradientTop,
      gradientWidth,
      gradientHeight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(gradientRect.inflate(1.5), const Radius.circular(5)),
      Paint()..color = AppColors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(gradientRect, const Radius.circular(4)),
      Paint()
        ..shader = ui.Gradient.linear(
          gradientRect.centerLeft,
          gradientRect.centerRight,
          <Color>[for (int i = 0; i <= 8; i++) Color(DivergingLut.argb((i / 8) * 2 - 1))],
          <double>[for (int i = 0; i <= 8; i++) i / 8],
        ),
    );
    paintLabel(
      canvas,
      '−',
      gradientRect.centerLeft + const Offset(-8, 0),
      alignment: Alignment.centerRight,
      style: canvasLabelBold,
    );
    paintLabel(
      canvas,
      '+',
      gradientRect.centerRight + const Offset(8, 0),
      alignment: Alignment.centerLeft,
      style: canvasLabelBold,
    );
    paintLabel(
      canvas,
      '0',
      gradientRect.topCenter + const Offset(0, -2),
      alignment: Alignment.bottomCenter,
      backdrop: false,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = SimColors.canvas);
    final WorldView view = viewFor(size);
    final bool silent = params.amplitude1 == 0 && params.amplitude2 == 0;
    final bool nodal = params.showNodalLines && _model.sameFrequency && !silent;

    canvas.save();
    canvas.clipRect(view.area);
    if (silent) {
      canvas.drawRect(view.area, Paint()..color = SimColors.equilibrium);
    } else {
      _paintField(canvas, view);
    }
    if (nodal) _paintNodalLines(canvas, view);

    final Offset s1 = view.toPixel(_model.first.position);
    final Offset s2 = view.toPixel(_model.second.position);
    final Offset listener = view.toPixel(params.listener);
    final Paint link = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = SimColors.marker.withValues(alpha: 0.75);
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(s1.dx, s1.dy)
          ..lineTo(listener.dx, listener.dy),
        dash: 5,
        gap: 4,
      ),
      link,
    );
    canvas.drawPath(
      dashPath(
        Path()
          ..moveTo(s2.dx, s2.dy)
          ..lineTo(listener.dx, listener.dy),
        dash: 5,
        gap: 4,
      ),
      link,
    );
    canvas.restore();

    canvas.drawRect(
      view.area,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.border
        ..strokeWidth = 1,
    );

    paintDot(canvas, s1, 7, fill: SimColors.waveA);
    paintSquare(canvas, s2, 6.5, fill: SimColors.waveB);
    paintLabel(
      canvas,
      'S₁',
      s1 + const Offset(0, -12),
      alignment: Alignment.bottomCenter,
      style: canvasLabelBold,
    );
    paintLabel(
      canvas,
      'S₂',
      s2 + const Offset(0, -12),
      alignment: Alignment.bottomCenter,
      style: canvasLabelBold,
    );
    paintDiamond(canvas, listener, 8, fill: SimColors.marker);
    paintLabel(
      canvas,
      'Pendengar',
      listener + const Offset(0, 12),
      alignment: Alignment.topCenter,
      style: canvasLabelBold,
    );

    if (silent) {
      paintLabel(canvas, 'Amplitudo kedua sumber 0%', view.area.center, style: canvasLabelBold);
    }
    if (!_model.sameFrequency && params.showNodalLines) {
      paintLabel(
        canvas,
        'Garis simpul hanya tampil bila f₁ = f₂',
        Offset(view.area.center.dx, view.area.bottom - 40),
      );
    }
    final String lambdaText = 'λ₁ = ${formatSignificant(_model.wavelengthOf(_model.first))} m';
    final bool lambdaOutside = view.area.left - 16 >= measureLabel(lambdaText).width;
    paintLabel(
      canvas,
      lambdaText,
      lambdaOutside
          ? Offset(view.area.left - 8, view.area.top + 6)
          : Offset(view.area.left + 8, view.area.top + 38),
      alignment: lambdaOutside ? Alignment.topRight : Alignment.centerLeft,
      backdrop: !lambdaOutside,
    );
    _paintScaleAndLegend(canvas, size, view, nodal);
  }

  @override
  bool shouldRepaint(InterferencePainter oldDelegate) =>
      oldDelegate.params != params || oldDelegate.clock != clock;
}
