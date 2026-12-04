import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';

class WaveMotion extends StatelessWidget {
  const WaveMotion({super.key, required this.animation, this.height = 120});

  final Animation<double> animation;
  final double height;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: RepaintBoundary(child: CustomPaint(painter: _WavePainter(animation))),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  static const List<_Layer> _layers = <_Layer>[
    _Layer(0.55, 0.30, 1.0, 0.00, AppColors.blue100, 0.55),
    _Layer(0.45, 0.22, 1.6, 1.10, AppColors.light, 0.40),
    _Layer(0.40, 0.16, 2.2, 2.30, AppColors.primary, 0.22),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double t = animation.value * 2 * math.pi;
    for (final _Layer layer in _layers) {
      final Path path = Path()..moveTo(0, size.height);
      final double base = size.height * layer.baseline;
      final double amplitude = size.height * layer.amplitude * 0.5;
      for (double x = 0; x <= size.width; x += 4) {
        final double y =
            base +
            amplitude *
                math.sin(
                  x / size.width * 2 * math.pi * layer.cycles + t * layer.speed + layer.phase,
                );
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = layer.color.withValues(alpha: layer.opacity));
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => oldDelegate.animation != animation;
}

class _Layer {
  const _Layer(this.baseline, this.amplitude, this.cycles, this.phase, this.color, this.opacity)
    : speed = 1;

  final double baseline;
  final double amplitude;
  final double cycles;
  final double phase;
  final Color color;
  final double opacity;
  final double speed;
}
