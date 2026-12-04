import 'package:app/app/app.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/materials/presentation/materials_screen.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_intro_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_screen.dart';
import 'package:app/features/virtual_lab/domain/experiment_mode.dart';
import 'package:app/features/virtual_lab/widgets/lab_screen.dart';
import 'package:app/features/virtual_lab/widgets/mode_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder inLab(Finder finder) => find.descendant(of: find.byType(LabScreen), matching: finder);

  testWidgets('alur utama di perangkat: splash, sambutan, murid, lab, materi, Bank Soal', (
    WidgetTester tester,
  ) async {
    final Device device = Device(tester, binding);
    await device.prepareScreenshots();
    await tester.pumpWidget(const ViswaApp());
    await tester.pump();
    if (find.byKey(const ValueKey<String>('loading')).evaluate().isNotEmpty) {
      await device.shot('00-splash');
    }

    await device.waitFor(find.text(welcomeHeading));
    expect(tester.takeException(), isNull);
    await device.shot('01-sambutan');
    await device.enterStudent();
    expect(tester.takeException(), isNull);
    await device.shot('01-beranda');

    await tester.tap(device.navItem(AppStrings.navLab));
    await device.waitFor(inLab(find.text(AppStrings.play)));
    await device.shot('02-lab-intro-diam');

    await device.press(inLab(find.text(AppStrings.play)));
    await device.settle(const Duration(seconds: 1));
    expect(inLab(find.text(AppStrings.pause)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await device.shot('03-lab-intro-berjalan');

    if (exerciseAudio) {
      await device.press(inLab(find.text(AppStrings.audioOff)));
      await device.waitFor(
        find.byWidgetPredicate(
          (Widget w) =>
              w is Text && (w.data == AppStrings.audioOn || w.data == 'Suara tidak tersedia'),
        ),
        timeout: const Duration(seconds: 15),
      );
      final bool on = inLab(find.text(AppStrings.audioOn)).evaluate().isNotEmpty;
      debugPrint('VISWA_IT audio status: ${on ? 'aktif' : 'tidak tersedia'}');
      await device.shot('04-lab-suara');
      if (on) {
        await device.press(inLab(find.text(AppStrings.audioOn)));
        await device.waitFor(inLab(find.text(AppStrings.audioOff)));
      }
    }

    for (final ExperimentMode mode in <ExperimentMode>[
      ExperimentMode.measure,
      ExperimentMode.twoSources,
      ExperimentMode.reflection,
      ExperimentMode.airPressure,
    ]) {
      await device.press(inLab(find.widgetWithText(ModeChip, mode.label)));
      await device.settle();
      final Finder play = inLab(find.text(AppStrings.play));
      if (play.evaluate().isNotEmpty) await device.press(play);
      await device.settle(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull, reason: mode.label);
      await device.shot('05-lab-${mode.name}');
    }

    await tester.tap(device.navItem(AppStrings.navMaterials));
    final List<Map<String, Object?>> ppt = await device.materialItems('ppt');
    await device.waitFor(
      find.descendant(
        of: find.byType(MaterialsScreen),
        matching: find.text(ppt.isEmpty ? 'Materi belum tersedia' : ppt.first['title']! as String),
      ),
    );
    await device.shot('06-materi');

    await tester.tap(device.navItem(AppStrings.navLab));
    await device.waitFor(inLab(find.text(AppStrings.pause)));
    expect(inLab(find.text(AppStrings.audioOn)), findsNothing);
    await device.press(inLab(find.text(AppStrings.pause)));
    await device.waitFor(inLab(find.text(AppStrings.play)));

    await tester.tap(device.navItem(AppStrings.navQuestions));
    final Map<String, Object?> bank = await device.readJson(
      'assets/questions/gelombang-bunyi.json',
    );
    final Finder bankCard = find.descendant(
      of: find.byType(QuestionBankScreen),
      matching: find.text(bank['title']! as String),
    );
    await device.waitFor(bankCard);
    await device.shot('07-bank-soal');
    await device.press(bankCard);
    await device.waitFor(find.byType(QuizIntroScreen));
    await device.shot('08-pengantar-kuis');
    await device.press(find.text('Mulai Latihan'));
    await device.waitFor(find.byType(QuizScreen));

    final Map<String, Object?> first =
        (bank['questions']! as List<Object?>).first! as Map<String, Object?>;
    final Map<String, Object?> correct = (first['options']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .firstWhere((Map<String, Object?> o) => o['id'] == first['correctOptionId']);
    final Finder questionList = find
        .descendant(of: find.byType(QuizScreen), matching: find.byType(Scrollable))
        .first;
    await device.press(find.text(correct['text']! as String), scrollable: questionList);
    await device.settle();
    await device.press(find.text('Kirim Jawaban'), scrollable: questionList);
    await device.settle();
    expect(find.textContaining('Jawabanmu sudah tersimpan'), findsOneWidget);
    expect(find.text('Benar'), findsNothing);
    expect(find.text('Penjelasan'), findsNothing);
    expect(tester.takeException(), isNull);
    await device.shot('09-soal-terkirim');

    await tester.tap(find.byTooltip('Keluar dari latihan'));
    await device.waitFor(find.text('Keluar dari latihan?'));
    await device.press(find.text('Keluar'));
    await device.settle();
    expect(find.byType(QuizScreen), findsNothing);
    await device.waitFor(find.byType(QuizIntroScreen));
    await tester.tap(
      find.descendant(of: find.byType(QuizIntroScreen), matching: find.byType(BackButton)),
    );
    await device.settle();
    await tester.tap(device.navItem(AppStrings.navHome));
    await device.waitFor(find.text(homeGreeting));
    expect(tester.takeException(), isNull);
  });
}
