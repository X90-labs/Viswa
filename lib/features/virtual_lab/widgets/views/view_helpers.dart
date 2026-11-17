import 'package:flutter/material.dart';

import '../../../../core/design/app_spacing.dart';
import '../../../../core/format/number_format.dart';
import '../../physics/wave_calculator.dart';
import '../lab_section.dart';
import '../readout_card.dart';

String milliseconds(double seconds) => formatSignificant(seconds * 1000);

ReadoutItem soundSpeedItem() => ReadoutItem(
  label: 'Cepat rambat (v)',
  value: formatInteger(WaveCalculator.soundSpeed),
  unit: 'm/s',
);

Widget readoutSection(List<Widget> cards) {
  return LabSection(
    title: 'Pembacaan',
    children: <Widget>[ReadoutGroup(cards: cards)],
  );
}

Widget gap() => const SizedBox(height: AppSpacing.lg);
