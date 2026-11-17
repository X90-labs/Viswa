import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';

enum OrganicIntensity {
  full(1.0, 1.0),
  medium(0.8, 0.9),
  light(0.6, 0.65);

  const OrganicIntensity(this.scale, this.opacity);

  final double scale;
  final double opacity;
}

class OrganicBackground extends StatelessWidget {
  const OrganicBackground({super.key, this.intensity = OrganicIntensity.medium, this.child});

  final OrganicIntensity intensity;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: OrganicPainter(intensity),
          child: child ?? const SizedBox.expand(),
        ),
      ),
    );
  }
}

class OrganicScrollView extends StatelessWidget {
  const OrganicScrollView({
    super.key,
    this.intensity = OrganicIntensity.medium,
    required this.child,
  });

  final OrganicIntensity intensity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size viewport = constraints.biggest;
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.height),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: OrganicPainter(intensity, reference: viewport),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: OrganicPainter.lowerShapeHeight(intensity, viewport),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: RepaintBoundary(child: child),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class OrganicPainter extends CustomPainter {
  const OrganicPainter(this.intensity, {this.reference});

  final OrganicIntensity intensity;
  final Size? reference;

  static const double _lowerHeight = 0.20;

  static double lowerShapeHeight(OrganicIntensity intensity, Size viewport) =>
      viewport.height * _lowerHeight * intensity.scale;

  Path _corner(Size size, Size ref, double widthFraction, double heightFraction) {
    final double bw = ref.width * widthFraction;
    final double bh = ref.height * heightFraction;
    final double w = size.width;
    return Path()
      ..moveTo(w - bw, 0)
      ..lineTo(w, 0)
      ..lineTo(w, bh)
      ..cubicTo(w - bw * 0.20, bh * 1.02, w - bw * 0.42, bh * 0.80, w - bw * 0.58, bh * 0.58)
      ..cubicTo(w - bw * 0.80, bh * 0.30, w - bw * 0.74, bh * 0.10, w - bw, 0)
      ..close();
  }

  void _layer(
    Canvas canvas,
    Size size,
    Size ref, {
    required double widthFraction,
    required double heightFraction,
    required List<Color> colors,
    required double alpha,
  }) {
    final double bw = ref.width * widthFraction;
    final double bh = ref.height * heightFraction;
    final Rect bounds = Rect.fromLTWH(size.width - bw, 0, bw, bh);
    final Paint paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: colors.map((Color c) => c.withValues(alpha: alpha)).toList(),
      ).createShader(bounds);
    canvas.drawPath(_corner(size, ref, widthFraction, heightFraction), paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Size ref = reference ?? size;
    final double s = intensity.scale;
    final double o = intensity.opacity;

    _layer(
      canvas,
      size,
      ref,
      widthFraction: 0.45 * s,
      heightFraction: 0.26 * s,
      colors: const <Color>[AppColors.ice, AppColors.ice],
      alpha: o,
    );
    _layer(
      canvas,
      size,
      ref,
      widthFraction: 0.36 * s,
      heightFraction: 0.20 * s,
      colors: const <Color>[AppColors.light, AppColors.ice],
      alpha: o,
    );
    _layer(
      canvas,
      size,
      ref,
      widthFraction: 0.27 * s,
      heightFraction: 0.135 * s,
      colors: const <Color>[AppColors.primary, AppColors.light],
      alpha: o,
    );

    canvas.save();
    canvas.translate(size.width, size.height);
    canvas.scale(-1, -1);
    final double lower = o * 0.7;
    _layer(
      canvas,
      size,
      ref,
      widthFraction: 0.30 * s,
      heightFraction: _lowerHeight * s,
      colors: const <Color>[AppColors.light, AppColors.ice],
      alpha: lower,
    );
    _layer(
      canvas,
      size,
      ref,
      widthFraction: 0.21 * s,
      heightFraction: 0.13 * s,
      colors: const <Color>[AppColors.deep, AppColors.light],
      alpha: lower,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(OrganicPainter oldDelegate) =>
      oldDelegate.intensity != intensity || oldDelegate.reference != reference;
}
