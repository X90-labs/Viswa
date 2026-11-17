import 'dart:math' as math;

import 'vec2.dart';
import 'wave_calculator.dart';

enum InterferenceKind { constructive, destructive, partial }

class WaveSource {
  const WaveSource({
    required this.position,
    required this.frequency,
    required this.amplitude,
    this.phase = 0,
  });

  final Vec2 position;
  final double frequency;
  final double amplitude;
  final double phase;
}

class InterferenceReading {
  const InterferenceReading({
    required this.distanceToFirst,
    required this.distanceToSecond,
    required this.pathDifferenceInWavelengths,
    required this.phaseDifference,
    required this.kind,
    required this.amplitudeRatio,
  });

  final double distanceToFirst;
  final double distanceToSecond;
  final double? pathDifferenceInWavelengths;
  final double phaseDifference;
  final InterferenceKind kind;
  final double amplitudeRatio;

  double get pathDifference => (distanceToFirst - distanceToSecond).abs();
}

class NodalCurve {
  const NodalCurve({required this.order, required this.points});

  final int order;
  final List<Vec2> points;
}

class InterferenceModel {
  InterferenceModel({
    required this.first,
    required this.second,
    this.speed = WaveCalculator.soundSpeed,
    this.distanceAttenuation = false,
  });

  static const double classificationTolerance = 20 * math.pi / 180;

  final WaveSource first;
  final WaveSource second;
  final double speed;
  final bool distanceAttenuation;

  bool get sameFrequency => first.frequency == second.frequency;

  double wavelengthOf(WaveSource source) =>
      WaveCalculator.wavelength(frequency: source.frequency, speed: speed);

  double _omega(WaveSource source) => WaveCalculator.angularFrequency(source.frequency);

  double _waveNumber(WaveSource source) => _omega(source) / speed;

  double attenuation(double distance) => distanceAttenuation ? 1 / math.sqrt(1 + distance) : 1.0;

  double _contribution(WaveSource source, double distance, double t) =>
      source.amplitude *
      attenuation(distance) *
      math.sin(_waveNumber(source) * distance - _omega(source) * t + source.phase);

  double fieldAt(Vec2 point, double t) => fieldAtXY(point.x, point.y, t);

  double fieldAtXY(double x, double y, double t) {
    final double dx1 = x - first.position.x;
    final double dy1 = y - first.position.y;
    final double dx2 = x - second.position.x;
    final double dy2 = y - second.position.y;
    return _contribution(first, math.sqrt(dx1 * dx1 + dy1 * dy1), t) +
        _contribution(second, math.sqrt(dx2 * dx2 + dy2 * dy2), t);
  }

  double _wrap(double angle) {
    final double wrapped = angle % (2 * math.pi);
    return wrapped > math.pi ? wrapped - 2 * math.pi : wrapped;
  }

  double _phaseOf(WaveSource source, double distance, double t) =>
      _waveNumber(source) * distance - _omega(source) * t + source.phase;

  double phaseDifferenceAt(Vec2 point, double t) {
    final double r1 = point.distanceTo(first.position);
    final double r2 = point.distanceTo(second.position);
    return _wrap(_phaseOf(second, r2, t) - _phaseOf(first, r1, t));
  }

  double _resultantRatio(double a1, double a2, double phaseDifference) {
    final double total = a1 + a2;
    if (total <= 0) return 0;
    final double squared = a1 * a1 + a2 * a2 + 2 * a1 * a2 * math.cos(phaseDifference);
    return math.sqrt(math.max(0, squared)) / total;
  }

  double steadyAmplitudeAt(Vec2 point) {
    if (!sameFrequency) {
      throw StateError('Amplitudo tetap hanya terdefinisi bila f₁ = f₂.');
    }
    final double r1 = point.distanceTo(first.position);
    final double r2 = point.distanceTo(second.position);
    final double a1 = first.amplitude * attenuation(r1);
    final double a2 = second.amplitude * attenuation(r2);
    final double delta = phaseDifferenceAt(point, 0);
    return math.sqrt(math.max(0, a1 * a1 + a2 * a2 + 2 * a1 * a2 * math.cos(delta)));
  }

  InterferenceReading read(Vec2 point, double t) {
    final double r1 = point.distanceTo(first.position);
    final double r2 = point.distanceTo(second.position);
    final double delta = phaseDifferenceAt(point, t);
    final InterferenceKind kind;
    if (delta.abs() <= classificationTolerance) {
      kind = InterferenceKind.constructive;
    } else if (delta.abs() >= math.pi - classificationTolerance) {
      kind = InterferenceKind.destructive;
    } else {
      kind = InterferenceKind.partial;
    }
    return InterferenceReading(
      distanceToFirst: r1,
      distanceToSecond: r2,
      pathDifferenceInWavelengths: sameFrequency ? (r1 - r2).abs() / wavelengthOf(first) : null,
      phaseDifference: delta,
      kind: kind,
      amplitudeRatio: _resultantRatio(
        first.amplitude * attenuation(r1),
        second.amplitude * attenuation(r2),
        delta,
      ),
    );
  }

  List<NodalCurve> nodalCurves({
    required bool destructive,
    required double extent,
    int samples = 96,
  }) {
    if (!sameFrequency) {
      throw StateError('Garis simpul hanya tetap bila f₁ = f₂.');
    }
    final Vec2 delta = second.position - first.position;
    final double separation = delta.length;
    if (separation == 0) return const <NodalCurve>[];

    final Vec2 axis = delta * (1 / separation);
    final Vec2 normal = Vec2(-axis.y, axis.x);
    final Vec2 center = (first.position + second.position) * 0.5;
    final double lambda = wavelengthOf(first);
    final double phaseCycles = (second.phase - first.phase) / (2 * math.pi);
    final double offset = destructive ? 0.5 : 0.0;
    final int bound = (separation / lambda).ceil() + 2;
    final double halfSeparation = separation / 2;

    final List<NodalCurve> curves = <NodalCurve>[];
    for (int m = -bound; m <= bound; m++) {
      final double pathDifference = lambda * (m + offset - phaseCycles);
      if (pathDifference.abs() >= separation - 1e-9) continue;

      final double a = pathDifference.abs() / 2;
      final List<Vec2> points = <Vec2>[];
      if (a < 1e-9) {
        for (int i = 0; i <= samples; i++) {
          final double y = -extent + 2 * extent * i / samples;
          points.add(center + normal * y);
        }
      } else {
        final double b = math.sqrt(halfSeparation * halfSeparation - a * a);
        final double sign = pathDifference > 0 ? -1 : 1;
        final double limit = _asinh(extent / b);
        for (int i = 0; i <= samples; i++) {
          final double s = -limit + 2 * limit * i / samples;
          final double along = sign * a * _cosh(s);
          final double across = b * _sinh(s);
          points.add(center + axis * along + normal * across);
        }
      }
      curves.add(NodalCurve(order: m, points: points));
    }
    return curves;
  }

  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  static double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;
  static double _asinh(double x) => math.log(x + math.sqrt(x * x + 1));
}
