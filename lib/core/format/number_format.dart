import 'dart:math' as math;

String formatSignificant(double value, {int digits = 3}) {
  assert(digits >= 1);
  if (value.isNaN || value.isInfinite) return '—';
  if (value == 0) return '0';

  final bool negative = value < 0;
  final String exponential = value.abs().toStringAsExponential(digits - 1);
  final int exponent = int.parse(exponential.split('e').last);
  final double rounded = double.parse(exponential);
  final int decimals = math.max(0, digits - 1 - exponent);

  final String text = _localize(rounded.toStringAsFixed(decimals));
  return negative ? '−$text' : text;
}

String formatFixed(double value, int decimals) {
  if (value.isNaN || value.isInfinite) return '—';
  final bool negative = value < 0 && double.parse(value.abs().toStringAsFixed(decimals)) != 0;
  final String text = _localize(value.abs().toStringAsFixed(decimals));
  return negative ? '−$text' : text;
}

String formatInteger(num value) => formatFixed(value.toDouble(), 0);

String _localize(String plain) {
  final List<String> parts = plain.split('.');
  final String integer = parts.first;
  final StringBuffer grouped = StringBuffer();
  for (int i = 0; i < integer.length; i++) {
    final int remaining = integer.length - i;
    grouped.write(integer[i]);
    if (remaining > 1 && remaining % 3 == 1) grouped.write('.');
  }
  return parts.length > 1 ? '$grouped,${parts[1]}' : grouped.toString();
}
