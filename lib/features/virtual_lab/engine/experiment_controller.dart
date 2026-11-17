import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/strings.dart';
import '../domain/experiment_mode.dart';
import '../domain/lab_params.dart';
import '../domain/lab_world.dart';
import '../domain/measurement_result.dart';
import '../domain/parameter_range.dart';
import '../physics/measurement_model.dart';
import '../physics/reflection_model.dart';
import '../physics/vec2.dart';
import '../physics/wave_calculator.dart';
import '../physics/wave_equation.dart';
import 'audio_engine.dart';
import 'simulation_clock.dart';

class ExperimentController extends ChangeNotifier {
  ExperimentController({required TickerProvider vsync, required this._audio})
    : clock = SimulationClock(vsync: vsync);

  static const int maxRecords = 8;
  static const int maxPulses = 6;
  static const double defaultPlotWidth = 320;

  final SimulationClock clock;
  final AudioEngine _audio;

  ExperimentMode _mode = ExperimentMode.intro;
  IntroParams _intro = const IntroParams();
  MeasureState _measure = const MeasureState();
  TwoSourcesParams _twoSources = const TwoSourcesParams();
  ReflectionParams _reflection = const ReflectionParams();
  PressureParams _pressure = const PressureParams();
  List<double> _pulses = const <double>[];

  AudioStatus _audioStatus = AudioStatus.off;
  String? _audioMessage;
  bool _audioChecked = false;
  int _audioGeneration = 0;

  String? _notice;
  double _plotWidth = defaultPlotWidth;
  bool _resumeAfterTab = false;
  bool _disposed = false;

  ExperimentMode get mode => _mode;
  IntroParams get intro => _intro;
  MeasureState get measure => _measure;
  TwoSourcesParams get twoSources => _twoSources;
  ReflectionParams get reflection => _reflection;
  PressureParams get pressure => _pressure;
  List<double> get pulses => List<double>.unmodifiable(_pulses);

  AudioStatus get audioStatus => _audioStatus;
  String? get audioMessage => _audioMessage;
  bool get supportsAudio => _mode != ExperimentMode.reflection;

  String? get notice => _notice;
  bool get isRunning => clock.isRunning;
  double get plotWidth => _plotWidth;
  double get metersPerPixel => LabWorld.axisLength / _plotWidth;
  double get secondsPerPixel =>
      LabWorld.scopePeriods * WaveCalculator.period(_measure.frequency) / _plotWidth;

  double get referenceFrequency {
    switch (_mode) {
      case ExperimentMode.intro:
        return _intro.frequency;
      case ExperimentMode.measure:
        return _measure.frequency;
      case ExperimentMode.twoSources:
        return _twoSources.frequency1;
      case ExperimentMode.reflection:
        return _reflection.frequency;
      case ExperimentMode.airPressure:
        return _pressure.frequency;
    }
  }

  MeasurementResult get currentObservation => MeasurementModel.evaluate(
    frequency: _measure.frequency,
    rulerA: _measure.rulerA,
    rulerB: _measure.rulerB,
    timeA: _measure.timeA,
    timeB: _measure.timeB,
    metersPerPixel: metersPerPixel,
    secondsPerPixel: secondsPerPixel,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    if (_audioStatus == AudioStatus.on) _audio.update(_tones());
    _notify();
  }

  double _apply(ParameterRange range, double requested) {
    final ClampedValue clamped = range.clamp(requested);
    _notice = clamped.adjusted ? AppStrings.clampNotice : null;
    return clamped.value;
  }

  void dismissNotice() {
    if (_notice == null) return;
    _notice = null;
    _notify();
  }

  void selectMode(ExperimentMode mode) {
    if (mode == _mode) return;
    unawaited(_stopAudio());
    clock.reset();
    _pulses = const <double>[];
    _resumeAfterTab = false;
    _notice = null;
    _mode = mode;
    _notify();
  }

  void play() {
    clock.start();
    _notify();
  }

  void pause() {
    clock.pause();
    _notify();
  }

  void togglePlay() => clock.isRunning ? pause() : play();

  bool get canStep => !clock.isRunning;

  void step() {
    if (clock.isRunning) return;
    clock.stepPhysical(WaveCalculator.period(referenceFrequency) / 4);
  }

  void setSpeed(double multiplier) {
    clock.setSpeedMultiplier(multiplier);
    _notify();
  }

  void reset() {
    unawaited(_stopAudio());
    clock.reset();
    _pulses = const <double>[];
    _resumeAfterTab = false;
    _notice = null;
    switch (_mode) {
      case ExperimentMode.intro:
        _intro = const IntroParams();
      case ExperimentMode.measure:
        _measure = const MeasureState();
      case ExperimentMode.twoSources:
        _twoSources = const TwoSourcesParams();
      case ExperimentMode.reflection:
        _reflection = const ReflectionParams();
      case ExperimentMode.airPressure:
        _pressure = const PressureParams();
    }
    _notify();
  }

  void suspendForTab() {
    _resumeAfterTab = clock.isRunning;
    clock.pause();
    unawaited(_stopAudio());
    _notify();
  }

  void resumeFromTab() {
    if (_resumeAfterTab) clock.start();
    _resumeAfterTab = false;
    _notify();
  }

  void onAppBackgrounded() {
    _resumeAfterTab = false;
    clock.pause();
    unawaited(_stopAudio());
    _notify();
  }

  void reportPlotWidth(double width) {
    if (!width.isFinite || width <= 0 || (width - _plotWidth).abs() < 0.5) return;
    _plotWidth = width;
    _notify();
  }

  void setIntroFrequency(double hz) {
    _intro = _intro.copyWith(frequency: _apply(LabRanges.frequency, hz));
    _changed();
  }

  void setIntroAmplitude(double percent) {
    _intro = _intro.copyWith(amplitude: _apply(LabRanges.amplitude, percent));
    _changed();
  }

  void setMeasureFrequency(double hz) {
    _measure = _measure.copyWith(frequency: _apply(LabRanges.frequency, hz));
    _changed();
  }

  void setSnapToCrest(bool value) {
    _measure = _measure.copyWith(snapToCrest: value);
    _notify();
  }

  double _snapRuler(double meters) {
    final double bounded = _apply(LabRanges.rulerPosition, meters);
    if (!_measure.snapToCrest) return bounded;
    final double crest = _measure.equation.nearestCrest(bounded, clock.physicalSeconds);
    return LabRanges.rulerPosition.clamp(crest).value;
  }

  double _snapTime(double fraction) {
    final double bounded = _apply(LabRanges.timeMarker, fraction);
    if (!_measure.snapToCrest) return bounded;
    final WaveEquation wave = _measure.equation;
    final double window = LabWorld.scopePeriods * wave.period;
    double tau = wave.nearestCrestTime(LabWorld.observationX, bounded * window);
    while (tau < 0) {
      tau += wave.period;
    }
    while (tau > window) {
      tau -= wave.period;
    }
    return (tau / window).clamp(0.0, 1.0).toDouble();
  }

  int placeRuler(double meters) {
    final double value = _snapRuler(meters);
    final int index = _nearestSlot(_measure.rulerA, _measure.rulerB, value);
    _measure = index == 0 ? _measure.copyWith(rulerA: value) : _measure.copyWith(rulerB: value);
    _notify();
    return index;
  }

  void setRuler(int index, double meters) {
    _checkMarkerIndex(index);
    final double value = _snapRuler(meters);
    _measure = index == 0 ? _measure.copyWith(rulerA: value) : _measure.copyWith(rulerB: value);
    _notify();
  }

  int placeTimeMarker(double fraction) {
    final double value = _snapTime(fraction);
    final int index = _nearestSlot(_measure.timeA, _measure.timeB, value);
    _measure = index == 0 ? _measure.copyWith(timeA: value) : _measure.copyWith(timeB: value);
    _notify();
    return index;
  }

  void setTimeMarker(int index, double fraction) {
    _checkMarkerIndex(index);
    final double value = _snapTime(fraction);
    _measure = index == 0 ? _measure.copyWith(timeA: value) : _measure.copyWith(timeB: value);
    _notify();
  }

  int _nearestSlot(double? a, double? b, double value) {
    if (a == null) return 0;
    if (b == null) return 1;
    return (value - a).abs() <= (value - b).abs() ? 0 : 1;
  }

  void _checkMarkerIndex(int index) {
    if (index != 0 && index != 1) {
      throw RangeError.range(index, 0, 1, 'index');
    }
  }

  void recordMeasurement() {
    final MeasurementResult result = currentObservation;
    if (result.isEmpty) return;
    final List<MeasurementResult> records = <MeasurementResult>[..._measure.records, result];
    final int overflow = records.length - maxRecords;
    _measure = _measure.copyWith(records: overflow > 0 ? records.sublist(overflow) : records);
    _notify();
  }

  void clearMeasurements() {
    _measure = _measure.cleared();
    _notice = null;
    _notify();
  }

  void setSeparation(double meters) {
    _twoSources = _twoSources.copyWith(separation: _apply(LabRanges.sourceDistance, meters));
    _changed();
  }

  void setFrequency1(double hz) {
    final double value = _apply(LabRanges.frequency, hz);
    _twoSources = _twoSources.copyWith(
      frequency1: value,
      frequency2: _twoSources.linkFrequencies ? value : null,
    );
    _changed();
  }

  void setFrequency2(double hz) {
    if (_twoSources.linkFrequencies) return;
    _twoSources = _twoSources.copyWith(frequency2: _apply(LabRanges.frequency, hz));
    _changed();
  }

  void setLinkFrequencies(bool linked) {
    _twoSources = _twoSources.copyWith(
      linkFrequencies: linked,
      frequency2: linked ? _twoSources.frequency1 : null,
    );
    _changed();
  }

  void setAmplitude1(double percent) {
    _twoSources = _twoSources.copyWith(amplitude1: _apply(LabRanges.amplitude, percent));
    _changed();
  }

  void setAmplitude2(double percent) {
    _twoSources = _twoSources.copyWith(amplitude2: _apply(LabRanges.amplitude, percent));
    _changed();
  }

  void setRelativePhase(double degrees) {
    _twoSources = _twoSources.copyWith(phaseDegrees: _apply(LabRanges.relativePhase, degrees));
    _changed();
  }

  void setShowNodalLines(bool value) {
    _twoSources = _twoSources.copyWith(showNodalLines: value);
    _notify();
  }

  void setDistanceAttenuation(bool value) {
    _twoSources = _twoSources.copyWith(distanceAttenuation: value);
    _notify();
  }

  void setListener(Vec2 point) {
    _twoSources = _twoSources.copyWith(listener: LabWorld.twoSources.clampPoint(point));
    _notify();
  }

  void setReflectionFrequency(double hz) {
    _reflection = _reflection.copyWith(frequency: _apply(LabRanges.frequency, hz));
    _changed();
  }

  void setWallDistance(double meters) {
    _reflection = _reflection.copyWith(wallDistance: _apply(LabRanges.wallDistance, meters));
    _keepReceiverInFront();
    _changed();
  }

  void setWallAngle(double degrees) {
    _reflection = _reflection.copyWith(wallAngleDegrees: _apply(LabRanges.wallAngle, degrees));
    _keepReceiverInFront();
    _changed();
  }

  void setReflectionCoefficient(double percent) {
    _reflection = _reflection.copyWith(
      reflectionCoefficient: _apply(LabRanges.reflectionCoefficient, percent),
    );
    _changed();
  }

  void setReflectionMode(ReflectionWaveMode mode) {
    if (mode == _reflection.mode) return;
    _reflection = _reflection.copyWith(mode: mode);
    _pulses = const <double>[];
    _notify();
  }

  void setReceiver(Vec2 point) {
    final Vec2 bounded = LabWorld.reflection.clampPoint(point);
    _reflection = _reflection.copyWith(receiver: _reflection.geometry.pushInFront(bounded));
    _notify();
  }

  void _keepReceiverInFront() {
    final ReflectionGeometry geometry = _reflection.geometry;
    final Vec2 receiver = _reflection.receiver;
    if (geometry.isInFront(receiver, margin: LabWorld.wallReceiverMargin - 1e-9)) return;
    _reflection = _reflection.copyWith(receiver: geometry.pushInFront(receiver));
    _notice = 'Penerima digeser agar tetap berada di sisi sumber dinding.';
  }

  bool get canFirePulse =>
      _mode == ExperimentMode.reflection && _reflection.mode == ReflectionWaveMode.pulse;

  void firePulse() {
    if (!canFirePulse) return;
    final double now = clock.physicalSeconds;
    final double exitRadius = _reflection.geometry.pulseExitRadius(LabWorld.reflection);
    final List<double> alive = _pulses
        .where((double start) => WaveCalculator.soundSpeed * (now - start) <= exitRadius)
        .toList();
    alive.add(now);
    _pulses = alive.length > maxPulses ? alive.sublist(alive.length - maxPulses) : alive;
    if (!clock.isRunning) clock.start();
    _notify();
  }

  void setPressureFrequency(double hz) {
    _pressure = _pressure.copyWith(frequency: _apply(LabRanges.frequency, hz));
    _changed();
  }

  void setPressureAmplitude(double percent) {
    _pressure = _pressure.copyWith(amplitude: _apply(LabRanges.amplitude, percent));
    _changed();
  }

  void setShowParticlePaths(bool value) {
    _pressure = _pressure.copyWith(showParticlePaths: value);
    _notify();
  }

  void setProbeX(double meters) {
    _pressure = _pressure.copyWith(probeX: _apply(LabRanges.probePosition, meters));
    _notify();
  }

  List<ToneSpec> _tones() {
    switch (_mode) {
      case ExperimentMode.intro:
        return <ToneSpec>[
          ToneSpec(frequency: _intro.frequency, gain: AudioLimits.gainFor(_intro.amplitude)),
        ];
      case ExperimentMode.measure:
        return <ToneSpec>[ToneSpec(frequency: _measure.frequency, gain: AudioLimits.gainFor(50))];
      case ExperimentMode.twoSources:
        return <ToneSpec>[
          ToneSpec(
            frequency: _twoSources.frequency1,
            gain: AudioLimits.gainFor(_twoSources.amplitude1, voices: 2),
          ),
          ToneSpec(
            frequency: _twoSources.secondFrequency,
            gain: AudioLimits.gainFor(_twoSources.amplitude2, voices: 2),
          ),
        ];
      case ExperimentMode.airPressure:
        return <ToneSpec>[
          ToneSpec(frequency: _pressure.frequency, gain: AudioLimits.gainFor(_pressure.amplitude)),
        ];
      case ExperimentMode.reflection:
        return const <ToneSpec>[];
    }
  }

  List<ToneSpec> get tones => _tones();

  Future<void> toggleAudio() async {
    if (!supportsAudio) return;
    if (_audioStatus == AudioStatus.preparing || _audioStatus == AudioStatus.unsupported) return;
    if (_audioStatus == AudioStatus.on) {
      final Future<void> stopping = _stopAudio();
      _notify();
      await stopping;
      return;
    }

    final int generation = ++_audioGeneration;
    _audioStatus = AudioStatus.preparing;
    _audioMessage = null;
    _notify();

    try {
      if (!_audioChecked) {
        final AudioAvailability availability = await _audio.initialize();
        _audioChecked = true;
        if (!availability.isSupported) {
          _audioStatus = AudioStatus.unsupported;
          _audioMessage = availability.reason;
          _notify();
          return;
        }
      }
      await _audio.start(_tones());
    } catch (error) {
      _audioStatus = AudioStatus.unsupported;
      _audioMessage = '$error';
      _notify();
      return;
    }

    if (generation != _audioGeneration || _disposed) {
      await _audio.stop();
      return;
    }
    _audioStatus = AudioStatus.on;
    _notify();
  }

  Future<void> _stopAudio() async {
    _audioGeneration++;
    if (_audioStatus == AudioStatus.on || _audioStatus == AudioStatus.preparing) {
      _audioStatus = AudioStatus.off;
    }
    await _audio.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    _audioGeneration++;
    unawaited(_audio.dispose());
    clock.dispose();
    super.dispose();
  }
}
