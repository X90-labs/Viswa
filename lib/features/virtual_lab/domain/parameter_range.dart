class ClampedValue {
  const ClampedValue(this.value, {required this.adjusted});

  final double value;
  final bool adjusted;
}

class ParameterRange {
  const ParameterRange({
    required this.min,
    required this.max,
    required this.step,
    required this.defaultValue,
  });

  final double min;
  final double max;
  final double step;
  final double defaultValue;

  int get divisions => ((max - min) / step).round();

  bool contains(double value) => value.isFinite && value >= min && value <= max;

  ClampedValue clamp(double value) {
    if (value.isNaN) {
      throw ArgumentError.value(value, 'value', 'bukan angka');
    }
    final double bounded = value < min ? min : (value > max ? max : value);
    return ClampedValue(bounded, adjusted: bounded != value);
  }

  double snap(double value) {
    final double bounded = clamp(value).value;
    final int steps = ((bounded - min) / step).round();
    final double snapped = double.parse((min + steps * step).toStringAsFixed(6));
    return snapped > max ? max : snapped;
  }
}

abstract final class LabRanges {
  static const frequency = ParameterRange(min: 100, max: 2000, step: 10, defaultValue: 440);
  static const amplitude = ParameterRange(min: 0, max: 100, step: 1, defaultValue: 50);
  static const sourceDistance = ParameterRange(min: 0.2, max: 3.0, step: 0.05, defaultValue: 1.0);
  static const relativePhase = ParameterRange(min: 0, max: 360, step: 5, defaultValue: 0);
  static const wallDistance = ParameterRange(min: 0.5, max: 3.0, step: 0.05, defaultValue: 2.0);
  static const wallAngle = ParameterRange(min: -45, max: 45, step: 1, defaultValue: 0);
  static const reflectionCoefficient = ParameterRange(min: 0, max: 100, step: 1, defaultValue: 100);
  static const rulerPosition = ParameterRange(min: 0, max: 4, step: 0.01, defaultValue: 1);
  static const timeMarker = ParameterRange(min: 0, max: 1, step: 0.005, defaultValue: 0);
  static const probePosition = ParameterRange(min: 0, max: 4, step: 0.01, defaultValue: 2);
  static const listenerX = ParameterRange(min: -2.5, max: 2.5, step: 0.05, defaultValue: 0);
  static const listenerY = ParameterRange(min: -2.0, max: 2.0, step: 0.05, defaultValue: 1.6);
  static const receiverX = ParameterRange(min: -0.5, max: 4.0, step: 0.05, defaultValue: 0);
  static const receiverY = ParameterRange(min: -2.0, max: 2.0, step: 0.05, defaultValue: 1.5);
}
