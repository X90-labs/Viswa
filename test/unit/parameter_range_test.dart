import 'package:app/core/format/number_format.dart';
import 'package:app/features/virtual_lab/domain/parameter_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ParameterRange', () {
    test('rentang bawaan sesuai spesifikasi', () {
      expect(LabRanges.frequency.min, 100);
      expect(LabRanges.frequency.max, 2000);
      expect(LabRanges.frequency.step, 10);
      expect(LabRanges.frequency.defaultValue, 440);
      expect(LabRanges.amplitude.max, 100);
      expect(LabRanges.sourceDistance.min, 0.2);
      expect(LabRanges.sourceDistance.max, 3.0);
      expect(LabRanges.relativePhase.max, 360);
      expect(LabRanges.wallDistance.defaultValue, 2.0);
      expect(LabRanges.wallAngle.min, -45);
      expect(LabRanges.wallAngle.max, 45);
      expect(LabRanges.reflectionCoefficient.defaultValue, 100);
    });

    test('clamp menandai nilai yang disesuaikan', () {
      final ClampedValue low = LabRanges.frequency.clamp(5);
      expect(low.value, 100);
      expect(low.adjusted, isTrue);

      final ClampedValue high = LabRanges.frequency.clamp(99999);
      expect(high.value, 2000);
      expect(high.adjusted, isTrue);

      final ClampedValue inside = LabRanges.frequency.clamp(440);
      expect(inside.value, 440);
      expect(inside.adjusted, isFalse);
    });

    test('clamp menolak NaN dan memetakan tak hingga ke batas', () {
      expect(() => LabRanges.frequency.clamp(double.nan), throwsArgumentError);
      expect(LabRanges.frequency.clamp(double.infinity).value, 2000);
      expect(LabRanges.frequency.clamp(double.negativeInfinity).value, 100);
    });

    test('snap membulatkan ke kelipatan langkah dan tetap dalam rentang', () {
      expect(LabRanges.frequency.snap(447), 450);
      expect(LabRanges.frequency.snap(443), 440);
      expect(LabRanges.sourceDistance.snap(1.012), closeTo(1.0, 1e-9));
      expect(LabRanges.sourceDistance.snap(1.03), closeTo(1.05, 1e-9));
      expect(LabRanges.frequency.snap(9999), 2000);
    });

    test('jumlah divisi slider sesuai langkah', () {
      expect(LabRanges.frequency.divisions, 190);
      expect(LabRanges.amplitude.divisions, 100);
      expect(LabRanges.relativePhase.divisions, 72);
      expect(LabRanges.wallAngle.divisions, 90);
    });

    test('contains menolak nilai di luar rentang atau tidak terbatas', () {
      expect(LabRanges.amplitude.contains(50), isTrue);
      expect(LabRanges.amplitude.contains(101), isFalse);
      expect(LabRanges.amplitude.contains(double.nan), isFalse);
      expect(LabRanges.amplitude.contains(double.infinity), isFalse);
    });
  });

  group('format angka Indonesia', () {
    test('tiga angka penting dengan koma desimal', () {
      expect(formatSignificant(440), '440');
      expect(formatSignificant(343 / 440), '0,780');
      expect(formatSignificant(2.2727), '2,27');
      expect(formatSignificant(0.00227), '0,00227');
      expect(formatSignificant(8.0547), '8,05');
    });

    test('pemisah ribuan memakai titik dan pembulatan tidak kehilangan orde', () {
      expect(formatSignificant(12566.37), '12.600');
      expect(formatSignificant(1234567), '1.230.000');
      expect(formatSignificant(9.996), '10,0');
      expect(formatSignificant(999.6), '1.000');
    });

    test('nol, negatif, dan nilai tidak terbatas', () {
      expect(formatSignificant(0), '0');
      expect(formatSignificant(-1.234), '−1,23');
      expect(formatSignificant(double.nan), '—');
      expect(formatSignificant(double.infinity), '—');
    });

    test('formatFixed dan formatInteger', () {
      expect(formatFixed(45, 1), '45,0');
      expect(formatFixed(-0.04, 1), '0,0');
      expect(formatFixed(-12.34, 1), '−12,3');
      expect(formatInteger(2000), '2.000');
      expect(formatInteger(440), '440');
    });
  });
}
