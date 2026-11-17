import 'dart:math' as math;

import '../physics/interference_model.dart';
import '../physics/pressure_model.dart';
import '../physics/reflection_model.dart';
import '../physics/vec2.dart';
import '../physics/wave_equation.dart';
import 'lab_world.dart';
import 'measurement_result.dart';

class IntroParams {
  const IntroParams({this.frequency = 440, this.amplitude = 50});

  final double frequency;
  final double amplitude;

  WaveEquation get equation => WaveEquation(amplitude: amplitude / 100, frequency: frequency);

  IntroParams copyWith({double? frequency, double? amplitude}) =>
      IntroParams(frequency: frequency ?? this.frequency, amplitude: amplitude ?? this.amplitude);
}

class MeasureState {
  const MeasureState({
    this.frequency = 440,
    this.rulerA,
    this.rulerB,
    this.timeA,
    this.timeB,
    this.snapToCrest = false,
    this.records = const <MeasurementResult>[],
  });

  static const Object _keep = Object();

  final double frequency;
  final double? rulerA;
  final double? rulerB;
  final double? timeA;
  final double? timeB;
  final bool snapToCrest;
  final List<MeasurementResult> records;

  WaveEquation get equation => WaveEquation(amplitude: 0.5, frequency: frequency);

  bool get hasMarkers => rulerA != null || rulerB != null || timeA != null || timeB != null;

  MeasureState copyWith({
    double? frequency,
    Object? rulerA = _keep,
    Object? rulerB = _keep,
    Object? timeA = _keep,
    Object? timeB = _keep,
    bool? snapToCrest,
    List<MeasurementResult>? records,
  }) => MeasureState(
    frequency: frequency ?? this.frequency,
    rulerA: identical(rulerA, _keep) ? this.rulerA : rulerA as double?,
    rulerB: identical(rulerB, _keep) ? this.rulerB : rulerB as double?,
    timeA: identical(timeA, _keep) ? this.timeA : timeA as double?,
    timeB: identical(timeB, _keep) ? this.timeB : timeB as double?,
    snapToCrest: snapToCrest ?? this.snapToCrest,
    records: records ?? this.records,
  );

  MeasureState cleared() => MeasureState(frequency: frequency, snapToCrest: snapToCrest);
}

class TwoSourcesParams {
  const TwoSourcesParams({
    this.separation = 1.0,
    this.frequency1 = 440,
    this.frequency2 = 440,
    this.amplitude1 = 50,
    this.amplitude2 = 50,
    this.phaseDegrees = 0,
    this.linkFrequencies = true,
    this.showNodalLines = true,
    this.distanceAttenuation = false,
    this.listener = const Vec2(0, 1.6),
  });

  final double separation;
  final double frequency1;
  final double frequency2;
  final double amplitude1;
  final double amplitude2;
  final double phaseDegrees;
  final bool linkFrequencies;
  final bool showNodalLines;
  final bool distanceAttenuation;
  final Vec2 listener;

  double get secondFrequency => linkFrequencies ? frequency1 : frequency2;

  InterferenceModel get model => InterferenceModel(
    first: WaveSource(
      position: Vec2(-separation / 2, 0),
      frequency: frequency1,
      amplitude: amplitude1 / 100,
    ),
    second: WaveSource(
      position: Vec2(separation / 2, 0),
      frequency: secondFrequency,
      amplitude: amplitude2 / 100,
      phase: phaseDegrees * math.pi / 180,
    ),
    distanceAttenuation: distanceAttenuation,
  );

  TwoSourcesParams copyWith({
    double? separation,
    double? frequency1,
    double? frequency2,
    double? amplitude1,
    double? amplitude2,
    double? phaseDegrees,
    bool? linkFrequencies,
    bool? showNodalLines,
    bool? distanceAttenuation,
    Vec2? listener,
  }) => TwoSourcesParams(
    separation: separation ?? this.separation,
    frequency1: frequency1 ?? this.frequency1,
    frequency2: frequency2 ?? this.frequency2,
    amplitude1: amplitude1 ?? this.amplitude1,
    amplitude2: amplitude2 ?? this.amplitude2,
    phaseDegrees: phaseDegrees ?? this.phaseDegrees,
    linkFrequencies: linkFrequencies ?? this.linkFrequencies,
    showNodalLines: showNodalLines ?? this.showNodalLines,
    distanceAttenuation: distanceAttenuation ?? this.distanceAttenuation,
    listener: listener ?? this.listener,
  );
}

enum ReflectionWaveMode { continuous, pulse }

class ReflectionParams {
  const ReflectionParams({
    this.frequency = 440,
    this.wallDistance = 2.0,
    this.wallAngleDegrees = 0,
    this.reflectionCoefficient = 100,
    this.mode = ReflectionWaveMode.continuous,
    this.receiver = const Vec2(0, 1.5),
  });

  final double frequency;
  final double wallDistance;
  final double wallAngleDegrees;
  final double reflectionCoefficient;
  final ReflectionWaveMode mode;
  final Vec2 receiver;

  ReflectionGeometry get geometry => ReflectionGeometry(
    source: LabWorld.reflectionSource,
    wallDistance: wallDistance,
    wallAngleDegrees: wallAngleDegrees,
  );

  ReflectionParams copyWith({
    double? frequency,
    double? wallDistance,
    double? wallAngleDegrees,
    double? reflectionCoefficient,
    ReflectionWaveMode? mode,
    Vec2? receiver,
  }) => ReflectionParams(
    frequency: frequency ?? this.frequency,
    wallDistance: wallDistance ?? this.wallDistance,
    wallAngleDegrees: wallAngleDegrees ?? this.wallAngleDegrees,
    reflectionCoefficient: reflectionCoefficient ?? this.reflectionCoefficient,
    mode: mode ?? this.mode,
    receiver: receiver ?? this.receiver,
  );
}

class PressureParams {
  const PressureParams({
    this.frequency = 440,
    this.amplitude = 50,
    this.showParticlePaths = false,
    this.probeX = 2.0,
  });

  final double frequency;
  final double amplitude;
  final bool showParticlePaths;
  final double probeX;

  PressureModel get model => PressureModel(frequency: frequency, amplitudePercent: amplitude);

  PressureParams copyWith({
    double? frequency,
    double? amplitude,
    bool? showParticlePaths,
    double? probeX,
  }) => PressureParams(
    frequency: frequency ?? this.frequency,
    amplitude: amplitude ?? this.amplitude,
    showParticlePaths: showParticlePaths ?? this.showParticlePaths,
    probeX: probeX ?? this.probeX,
  );
}
