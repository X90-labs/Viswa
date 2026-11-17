import 'dart:math' as math;

import '../domain/lab_world.dart';
import '../domain/measurement_result.dart';
import 'wave_calculator.dart';

class Observation {
  const Observation(this.value, this.uncertainty);

  final double value;
  final double uncertainty;
}

abstract final class MeasurementModel {
  static Observation? wavelength({
    required double? markerA,
    required double? markerB,
    required double metersPerPixel,
  }) {
    if (markerA == null || markerB == null) return null;
    final double distance = (markerB - markerA).abs();
    if (distance <= 0) return null;
    return Observation(distance, metersPerPixel);
  }

  static Observation? period({
    required double? fractionA,
    required double? fractionB,
    required double windowSeconds,
    required double secondsPerPixel,
  }) {
    if (fractionA == null || fractionB == null) return null;
    final double elapsed = (fractionB - fractionA).abs() * windowSeconds;
    if (elapsed <= 0) return null;
    return Observation(elapsed, secondsPerPixel);
  }

  static MeasurementResult evaluate({
    required double frequency,
    required double? rulerA,
    required double? rulerB,
    required double? timeA,
    required double? timeB,
    required double metersPerPixel,
    required double secondsPerPixel,
    double speed = WaveCalculator.soundSpeed,
  }) {
    final double windowSeconds = LabWorld.scopePeriods * WaveCalculator.period(frequency);
    final Observation? lambda = wavelength(
      markerA: rulerA,
      markerB: rulerB,
      metersPerPixel: metersPerPixel,
    );
    final Observation? t = period(
      fractionA: timeA,
      fractionB: timeB,
      windowSeconds: windowSeconds,
      secondsPerPixel: secondsPerPixel,
    );

    double? observedSpeed;
    double? speedUncertainty;
    double? deviation;
    if (lambda != null && t != null) {
      observedSpeed = lambda.value / t.value;
      final double relative = math.sqrt(
        math.pow(lambda.uncertainty / lambda.value, 2) + math.pow(t.uncertainty / t.value, 2),
      );
      speedUncertainty = observedSpeed * relative;
      deviation = (observedSpeed - speed) / speed * 100;
    }

    return MeasurementResult(
      configuredFrequency: frequency,
      wavelength: lambda?.value,
      wavelengthUncertainty: lambda?.uncertainty,
      period: t?.value,
      periodUncertainty: t?.uncertainty,
      frequency: t == null ? null : 1 / t.value,
      frequencyUncertainty: t == null ? null : t.uncertainty / (t.value * t.value),
      speed: observedSpeed,
      speedUncertainty: speedUncertainty,
      speedDeviationPercent: deviation,
    );
  }
}
