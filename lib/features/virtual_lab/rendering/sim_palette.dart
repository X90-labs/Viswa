import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../../core/design/app_colors.dart';
import '../../../core/design/sim_colors.dart';

Color _ramp(double v, List<Color> colors, List<double> stops) {
  for (int i = 1; i < stops.length; i++) {
    if (v <= stops[i]) {
      final double span = stops[i] - stops[i - 1];
      return Color.lerp(colors[i - 1], colors[i], (v - stops[i - 1]) / span)!;
    }
  }
  return colors.last;
}

Color divergingColor(double signedValue) {
  final double v = signedValue.clamp(-1.0, 1.0).toDouble();
  if (v >= 0) {
    return _ramp(
      v,
      const <Color>[
        SimColors.equilibrium,
        AppColors.light,
        SimColors.compressionSoft,
        SimColors.compression,
      ],
      const <double>[0, 0.35, 0.7, 1],
    );
  }
  return _ramp(
    -v,
    const <Color>[SimColors.equilibrium, SimColors.rarefactionSoft, SimColors.rarefaction],
    const <double>[0, 0.5, 1],
  );
}

double signedGain(double value, double reference, {double gamma = 0.6}) {
  if (reference <= 0 || value == 0) return 0;
  final double magnitude = math.pow(math.min(1.0, value.abs() / reference), gamma).toDouble();
  return value < 0 ? -magnitude : magnitude;
}

abstract final class DivergingLut {
  static const int size = 513;

  static final Int32List _table = _build();

  static Int32List _build() {
    final Int32List table = Int32List(size);
    for (int i = 0; i < size; i++) {
      final double s = i / (size - 1) * 2 - 1;
      table[i] = divergingColor(signedGain(s, 1.0)).toARGB32();
    }
    return table;
  }

  static int argb(double signedValue) {
    final double clamped = signedValue < -1 ? -1 : (signedValue > 1 ? 1 : signedValue);
    return _table[((clamped + 1) / 2 * (size - 1)).round()];
  }
}
