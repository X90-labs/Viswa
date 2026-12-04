import 'package:app/app/app.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/features/question_bank/presentation/teacher/teacher_question_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support.dart';

void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'alur guru di perangkat: kode akses, penampil kunci, dan ganti peran',
    (WidgetTester tester) async {
      final Device device = Device(tester, binding);
      await device.prepareScreenshots();
      await tester.pumpWidget(const ViswaApp());
      await device.waitFor(find.text(welcomeHeading));

      await device.press(find.text('Masuk sebagai Guru'));
      await device.waitFor(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '${teacherTestCode}x');
      await tester.pump();
      await device.press(find.text('Masuk'));
      await device.waitFor(find.textContaining('Kode akses salah'));
      expect(find.textContaining(teacherTestCode), findsNothing);
      await device.shot('t-00-kode-salah');

      await tester.enterText(find.byType(TextField), teacherTestCode);
      await tester.pump();
      await device.press(find.text('Masuk'));
      await device.waitFor(find.text(teacherGreeting));
      await device.shot('t-01-beranda-guru');

      await tester.tap(device.navItem(AppStrings.navQuestions));
      await device.waitFor(find.byType(QuestionBankScreen));
      final Finder card = find.descendant(
        of: find.byType(QuestionBankScreen),
        matching: find.text('Gelombang Bunyi'),
      );
      await device.waitFor(card);
      await device.press(card);
      await device.waitFor(find.byType(TeacherQuestionScreen));
      expect(find.text('Jawaban benar'), findsWidgets);
      expect(find.text('Penjelasan'), findsOneWidget);
      expect(find.textContaining('Sisa waktu'), findsNothing);
      await device.shot('t-02-penampil-guru');

      await tester.tap(
        find.descendant(of: find.byType(TeacherQuestionScreen), matching: find.byType(BackButton)),
      );
      await device.settle();
      await tester.tap(device.navItem(AppStrings.navHome));
      await device.waitFor(find.text(teacherGreeting));
      await device.press(find.byTooltip(AppStrings.switchRole));
      await device.waitFor(find.text(AppStrings.switchRoleTitle));
      await device.press(find.widgetWithText(FilledButton, AppStrings.switchRole));
      await device.waitFor(find.text(welcomeHeading));
      expect(tester.takeException(), isNull);
    },
    skip: teacherTestCode.isEmpty,
  );
}
