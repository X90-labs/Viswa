import 'dart:math' as math;

import '../../../core/format/number_format.dart';
import '../domain/lab_params.dart';
import '../domain/measurement_result.dart';
import '../physics/interference_model.dart';
import '../physics/reflection_model.dart';
import '../physics/wave_calculator.dart';

String _state(bool running) => running ? 'Simulasi berjalan.' : 'Simulasi dijeda.';

String describeIntro(IntroParams params, {required bool running}) {
  final double lambda = WaveCalculator.wavelength(frequency: params.frequency);
  return 'Gelombang dengan frekuensi ${formatInteger(params.frequency)} hertz, '
      'panjang gelombang ${formatSignificant(lambda)} meter, '
      'amplitudo ${formatInteger(params.amplitude)} persen. ${_state(running)}';
}

String describeMeasure(MeasureState state, MeasurementResult observation, {required bool running}) {
  final double lambda = WaveCalculator.wavelength(frequency: state.frequency);
  final StringBuffer text = StringBuffer(
    'Gelombang dengan frekuensi ${formatInteger(state.frequency)} hertz, '
    'panjang gelombang ${formatSignificant(lambda)} meter. ',
  );
  if (observation.wavelength != null) {
    text.write('Jarak antar penanda ${formatSignificant(observation.wavelength!)} meter. ');
  }
  if (observation.period != null) {
    text.write(
      'Selang waktu antar penanda ${formatSignificant(observation.period! * 1000)} milidetik. ',
    );
  }
  if (observation.speed != null) {
    text.write('Cepat rambat teramati ${formatSignificant(observation.speed!)} meter per detik. ');
  }
  if (observation.isEmpty) {
    text.write('Penanda ukur belum ditempatkan. ');
  }
  text.write(_state(running));
  return text.toString();
}

String describeInterferenceKind(InterferenceKind kind) {
  switch (kind) {
    case InterferenceKind.constructive:
      return 'konstruktif';
    case InterferenceKind.destructive:
      return 'destruktif';
    case InterferenceKind.partial:
      return 'sebagian';
  }
}

String describeTwoSources(
  TwoSourcesParams params,
  InterferenceReading reading, {
  required bool running,
}) {
  return 'Medan interferensi dua sumber bunyi berjarak ${formatFixed(params.separation, 2)} meter, '
      'frekuensi ${formatInteger(params.frequency1)} dan ${formatInteger(params.secondFrequency)} hertz, '
      'fase relatif ${formatInteger(params.phaseDegrees)} derajat. '
      'Di posisi pendengar selisih lintasan ${formatFixed(reading.pathDifference, 2)} meter, '
      'interferensi ${describeInterferenceKind(reading.kind)}. ${_state(running)}';
}

String describeReflection(ReflectionParams params, SpecularPath? path, {required bool running}) {
  final StringBuffer text = StringBuffer(
    'Dinding pemantul pada jarak ${formatFixed(params.wallDistance, 2)} meter '
    'dengan orientasi ${formatInteger(params.wallAngleDegrees)} derajat, '
    'koefisien pantul ${formatInteger(params.reflectionCoefficient)} persen. ',
  );
  if (path == null) {
    text.write('Tidak ada pantulan spekular ke penerima. ');
  } else {
    text.write(
      'Sudut datang ${formatFixed(path.incidenceAngle * 180 / math.pi, 1)} derajat, '
      'sudut pantul ${formatFixed(path.reflectionAngle * 180 / math.pi, 1)} derajat. ',
    );
  }
  text.write(_state(running));
  return text.toString();
}

String describePressure(PressureParams params, {required bool running}) {
  final double lambda = WaveCalculator.wavelength(frequency: params.frequency);
  return 'Gelombang longitudinal dalam tabung udara, frekuensi ${formatInteger(params.frequency)} hertz, '
      'amplitudo ${formatInteger(params.amplitude)} persen, panjang gelombang ${formatSignificant(lambda)} meter. '
      'Probe berada di ${formatFixed(params.probeX, 2)} meter. ${_state(running)}';
}
