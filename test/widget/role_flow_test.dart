import 'dart:ui' as ui;

import 'package:app/app/role_gate.dart';
import 'package:app/app/shell/app_shell.dart';
import 'package:app/core/assets.dart';
import 'package:app/core/audio/sfx.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/onboarding/welcome_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_intro_screen.dart';
import 'package:app/features/question_bank/presentation/teacher/teacher_question_screen.dart';
import 'package:app/features/role/domain/teacher_access.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:app/features/role/presentation/teacher_access_screen.dart';
import 'package:app/features/role/state/teacher_access_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_sfx_engine.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';

Finder _avatar(String asset) => find.byWidgetPredicate(
  (Widget widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName == asset,
);

Future<AppHandle> _welcome(
  WidgetTester tester, {
  ui.Size size = const ui.Size(412, 915),
  double textScale = 1.0,
  TeacherAccessCodeVerifier? verifier,
  MemoryAssetBundle? bundle,
}) async {
  final AppHandle app = await pumpApp(
    tester,
    bundle: bundle,
    home: const RoleGate(),
    size: size,
    textScale: textScale,
    teacherVerifier: verifier,
  );
  await settleFrames(tester);
  await tester.pump(const Duration(milliseconds: 800));
  return app;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final Finder finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openTeacherAccess(WidgetTester tester) async {
  await _tapText(tester, AppStrings.teacherCardAction);
  expect(find.byType(TeacherAccessScreen), findsOneWidget);
}

Future<void> _submitCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(TextField), code);
  await tester.pump();
  await tester.tap(find.text(AppStrings.teacherAccessSubmit));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _enterTeacher(WidgetTester tester) async {
  await _openTeacherAccess(tester);
  await _submitCode(tester, kTestTeacherCode);
  await tester.pump(const Duration(milliseconds: 600));
  await settleFrames(tester, frames: 6);
}

Future<void> _switchRole(WidgetTester tester) async {
  await tester.tap(find.byTooltip(AppStrings.switchRole));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.widgetWithText(FilledButton, AppStrings.switchRole));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(loadAppFonts);

  group('layar sambutan', () {
    testWidgets('menampilkan judul, deskripsi, logo UNESA dan VISWA, dan dua kartu peran', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _welcome(tester);
      expect(find.text('Selamat Datang di VisWa!'), findsOneWidget);
      expect(
        find.text('Pilih peranmu untuk mulai menjelajahi laboratorium virtual gelombang bunyi.'),
        findsOneWidget,
      );
      expect(find.text('Berperan sebagai Guru'), findsOneWidget);
      expect(find.text('Berperan sebagai Murid'), findsOneWidget);
      expect(find.bySemanticsLabel('Logo VISWA'), findsOneWidget);
      expect(find.bySemanticsLabel('Logo Universitas Negeri Surabaya'), findsOneWidget);
      expect(find.bySemanticsIdentifier('welcome.student'), findsOneWidget);
      expect(find.bySemanticsIdentifier('welcome.teacher'), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      semantics.dispose();
    });

    testWidgets('kartu peran memakai avatar guru dan murid, bukan ikon ilustrasi', (
      WidgetTester tester,
    ) async {
      await _welcome(tester);
      expect(_avatar(AppAssets.avatarTeacher), findsOneWidget);
      expect(_avatar(AppAssets.avatarStudent), findsOneWidget);
      expect(find.byIcon(Icons.co_present_rounded), findsNothing);
      expect(find.byIcon(Icons.person_rounded), findsNothing);
    });

    testWidgets('aset avatar hilang: ikon cadangan tampil dan kartu tetap berfungsi', (
      WidgetTester tester,
    ) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.removeWhere((String path) => path.contains('avatar-'));
      final AppHandle app = await _welcome(tester, bundle: bundle);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.co_present_rounded), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      await tester.tap(find.bySemanticsIdentifier('welcome.student'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.services.roleSession.isStudent, isTrue);
    });

    testWidgets('kartu guru di urutan pertama dan keduanya memenuhi target sentuh 48 dp', (
      WidgetTester tester,
    ) async {
      await _welcome(tester, size: const ui.Size(1000, 700));
      final Rect teacher = tester.getRect(find.text(AppStrings.teacherCardTitle));
      final Rect student = tester.getRect(find.text(AppStrings.studentCardTitle));
      expect(teacher.left, lessThan(student.left));
      for (final String action in <String>[
        AppStrings.teacherCardAction,
        AppStrings.studentCardAction,
      ]) {
        final Size size = tester.getSize(find.widgetWithText(FilledButton, action));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });

    for (final ui.Size size in <ui.Size>[const ui.Size(412, 915), const ui.Size(392, 830)]) {
      testWidgets(
        'ponsel potret: kedua tombol peran terlihat tanpa menggulir (${size.width.toInt()}×${size.height.toInt()})',
        (WidgetTester tester) async {
          await _welcome(tester, size: size);
          for (final String action in <String>[
            AppStrings.teacherCardAction,
            AppStrings.studentCardAction,
          ]) {
            final Rect rect = tester.getRect(find.text(action));
            expect(rect.bottom, lessThanOrEqualTo(size.height), reason: action);
            expect(rect.top, greaterThanOrEqualTo(0), reason: action);
          }
        },
      );
    }

    testWidgets('tidak mengalihkan otomatis: tetap di sambutan sampai peran dipilih', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await tester.pump(const Duration(minutes: 5));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(app.services.roleSession.hasRole, isFalse);
    });

    for (final (ui.Size size, double scale, String name) in <(ui.Size, double, String)>[
      (const ui.Size(320, 568), 1.0, 'ponsel kecil'),
      (const ui.Size(320, 568), 2.0, 'ponsel kecil teks 200%'),
      (const ui.Size(412, 915), 1.3, 'ponsel potret teks 130%'),
      (const ui.Size(800, 360), 1.0, 'ponsel lanskap'),
      (const ui.Size(768, 1024), 1.0, 'tablet sedang'),
      (const ui.Size(1280, 800), 1.0, 'tablet lebar'),
    ]) {
      testWidgets('tanpa overflow dan kedua kartu dapat dijangkau ($name)', (
        WidgetTester tester,
      ) async {
        await _welcome(tester, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text(AppStrings.teacherCardAction), findsOneWidget);
        expect(find.text(AppStrings.studentCardAction), findsOneWidget);
        final Finder scroll = find.byType(SingleChildScrollView).first;
        await tester.drag(scroll, const Offset(0, -2000));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('reduced motion: kartu langsung tampil penuh tanpa animasi masuk', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(tester, home: const WelcomeScreen());
      final Iterable<FadeTransition> fades = tester.widgetList<FadeTransition>(
        find.descendant(of: find.byType(WelcomeScreen), matching: find.byType(FadeTransition)),
      );
      final List<FadeTransition> entrance = fades
          .where((FadeTransition fade) => fade.child is SlideTransition)
          .toList();
      expect(entrance, hasLength(3));
      for (final FadeTransition fade in entrance) {
        expect(fade.opacity.value, 1.0);
      }
    });
  });

  group('masuk sebagai murid', () {
    testWidgets('memilih murid membuka Beranda murid dengan lencana dan satu AppShell', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      expect(app.services.roleSession.role, UserRole.student);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
      expect(find.text('Mode Murid'), findsOneWidget);
      expect(find.text('Halo! Siap eksplorasi bunyi?'), findsOneWidget);
      expect(find.text(AppStrings.navQuestions), findsWidgets);
    });

    testWidgets('murid: bank soal membuka pengantar kuis, bukan penampil kunci guru', (
      WidgetTester tester,
    ) async {
      await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      await openTab(tester, AppStrings.navQuestions);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(InkWell).first);
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuizIntroScreen), findsOneWidget);
      expect(find.byType(TeacherQuestionScreen), findsNothing);
      expect(find.text('Jawaban benar'), findsNothing);
      expect(find.text('Penjelasan'), findsNothing);
    });

    testWidgets('murid dapat membuka Virtual Lab', (WidgetTester tester) async {
      await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      await openTab(tester, AppStrings.navLab);
      expect(find.text('Mulai'), findsWidgets);
    });
  });

  group('akses guru', () {
    testWidgets(
      'layar kode: input tersamarkan, tombol tampil/sembunyi, kembali, dan tombol Masuk',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await _welcome(tester);
        await _openTeacherAccess(tester);
        expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
        expect(find.bySemanticsIdentifier('teacher.access_code'), findsOneWidget);
        expect(find.bySemanticsIdentifier('teacher.submit_code'), findsOneWidget);
        expect(find.text(AppStrings.teacherAccessSubmit), findsOneWidget);

        await tester.tap(find.byTooltip(AppStrings.teacherAccessShow));
        await tester.pump();
        expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
        await tester.tap(find.byTooltip(AppStrings.teacherAccessHide));
        await tester.pump();
        expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
        semantics.dispose();
      },
    );

    testWidgets('kode kosong: pesan validasi tanpa mengurangi percobaan', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _openTeacherAccess(tester);
      await tester.tap(find.text(AppStrings.teacherAccessSubmit));
      await tester.pump();
      expect(find.text(AppStrings.teacherAccessEmpty), findsOneWidget);
      expect(app.services.teacherAccess.attemptsLeft, 5);
      expect(app.services.roleSession.hasRole, isFalse);
    });

    testWidgets(
      'kode salah: pesan galat dengan sisa percobaan, kode tidak ditampilkan, tetap di layar',
      (WidgetTester tester) async {
        final AppHandle app = await _welcome(tester);
        await _openTeacherAccess(tester);
        const String typed = 'tebakan-salah-xyz';
        await _submitCode(tester, typed);
        expect(find.text('Kode akses salah. Sisa percobaan: 4.'), findsOneWidget);
        expect(
          find.byWidgetPredicate((Widget w) => w is Text && (w.data ?? '').contains(typed)),
          findsNothing,
        );
        expect(find.textContaining(kTestTeacherCode), findsNothing);
        expect(app.services.roleSession.hasRole, isFalse);
        expect(find.byType(TeacherAccessScreen), findsOneWidget);
        expect(find.byType(AppShell), findsNothing);
      },
    );

    testWidgets('mencoba lagi setelah salah dengan kode benar berhasil masuk sebagai guru', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _openTeacherAccess(tester);
      await _submitCode(tester, 'salah');
      expect(find.textContaining('Kode akses salah'), findsOneWidget);
      await _submitCode(tester, kTestTeacherCode);
      await tester.pump(const Duration(milliseconds: 600));
      await settleFrames(tester, frames: 6);
      expect(app.services.roleSession.role, UserRole.teacher);
      expect(find.byType(TeacherAccessScreen), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
      expect(find.text('Mode Guru'), findsOneWidget);
      expect(find.text('Halo, Guru! Siap mendampingi kelas?'), findsOneWidget);
    });

    testWidgets('keadaan memeriksa: indikator, tombol nonaktif, lalu hasil', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(
        tester,
        home: const RoleGate(),
        teacherMinCheck: const Duration(milliseconds: 400),
      );
      await settleFrames(tester);
      await tester.pump(const Duration(milliseconds: 800));
      await _openTeacherAccess(tester);
      await tester.enterText(find.byType(TextField), 'salah');
      await tester.pump();
      await tester.tap(find.text(AppStrings.teacherAccessSubmit));
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.services.teacherAccess.isVerifying, isTrue);
      expect(find.text(AppStrings.teacherAccessChecking), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final FilledButton button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text(AppStrings.teacherAccessChecking),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(app.services.teacherAccess.status, TeacherAccessStatus.denied);
      expect(find.text(AppStrings.teacherAccessChecking), findsNothing);
    });

    testWidgets(
      'lima kali salah mengunci dengan hitung mundur; tombol nonaktif; pulih setelah waktu',
      (WidgetTester tester) async {
        final AppHandle app = await _welcome(tester);
        await _openTeacherAccess(tester);
        for (int i = 0; i < 5; i++) {
          await _submitCode(tester, 'salah-$i');
        }
        expect(find.textContaining('Terlalu banyak percobaan salah'), findsOneWidget);
        expect(find.textContaining('30 detik'), findsOneWidget);
        final FilledButton button = tester.widget<FilledButton>(
          find.ancestor(
            of: find.text(AppStrings.teacherAccessSubmit),
            matching: find.byType(FilledButton),
          ),
        );
        expect(button.onPressed, isNull);
        expect(find.textContaining(kTestTeacherCode), findsNothing);

        await _submitCode(tester, kTestTeacherCode);
        expect(app.services.roleSession.hasRole, isFalse);

        app.clock.advanceSeconds(31);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.textContaining('Terlalu banyak percobaan salah'), findsNothing);
        await _submitCode(tester, kTestTeacherCode);
        await tester.pump(const Duration(milliseconds: 600));
        expect(app.services.roleSession.role, UserRole.teacher);
      },
    );

    testWidgets(
      'masuk kembali saat masih terkunci: pesan dan hitung mundur tampil, lalu pulih sendiri',
      (WidgetTester tester) async {
        final AppHandle app = await _welcome(tester);
        await _openTeacherAccess(tester);
        for (int i = 0; i < 5; i++) {
          await _submitCode(tester, 'salah');
        }
        await tester.tap(find.byType(BackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await _openTeacherAccess(tester);
        expect(find.textContaining('Terlalu banyak percobaan salah'), findsOneWidget);
        FilledButton button() => tester.widget<FilledButton>(
          find.ancestor(
            of: find.text(AppStrings.teacherAccessSubmit),
            matching: find.byType(FilledButton),
          ),
        );
        expect(button().onPressed, isNull);

        app.clock.advanceSeconds(31);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.textContaining('Terlalu banyak percobaan salah'), findsNothing);
        expect(button().onPressed, isNotNull);
        await _submitCode(tester, kTestTeacherCode);
        await tester.pump(const Duration(milliseconds: 600));
        expect(app.services.roleSession.role, UserRole.teacher);
      },
    );

    testWidgets('mengetik kembali menghapus pesan galat lama tetapi tidak menghapus kunci', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _openTeacherAccess(tester);
      await tester.tap(find.text(AppStrings.teacherAccessSubmit));
      await tester.pump();
      expect(find.text(AppStrings.teacherAccessEmpty), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a');
      await tester.pump();
      expect(find.text(AppStrings.teacherAccessEmpty), findsNothing);

      await _submitCode(tester, 'salah');
      expect(find.textContaining('Kode akses salah'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'sal');
      await tester.pump();
      expect(find.textContaining('Kode akses salah'), findsNothing);
      expect(app.services.teacherAccess.attemptsLeft, 4);
    });

    testWidgets('kode belum dikonfigurasi: pesan jelas, tidak ada akses, tombol nonaktif', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester, verifier: ConfiguredCodeVerifier(null));
      await _openTeacherAccess(tester);
      expect(find.text(AppStrings.teacherAccessNotConfigured), findsOneWidget);
      final FilledButton button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text(AppStrings.teacherAccessSubmit),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
      expect(app.services.roleSession.hasRole, isFalse);
    });

    testWidgets('kembali dari layar kode (tombol dan sistem) menuju sambutan tanpa peran', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _openTeacherAccess(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(TeacherAccessScreen), findsNothing);

      await _openTeacherAccess(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(app.services.roleSession.hasRole, isFalse);
    });

    testWidgets('guru: Bank Soal membuka penampil kunci, bukan pengantar kuis', (
      WidgetTester tester,
    ) async {
      await _welcome(tester);
      await _enterTeacher(tester);
      await openTab(tester, AppStrings.navQuestions);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(InkWell).first);
      await settleFrames(tester, frames: 8);
      expect(find.byType(TeacherQuestionScreen), findsOneWidget);
      expect(find.byType(QuizIntroScreen), findsNothing);
    });
  });

  group('ganti peran', () {
    testWidgets('murid → sambutan → guru memerlukan kode lagi dan membuang state lama', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      app.services.quizSessions.begin((await app.services.questions.load()).entries.first.bank!);
      expect(app.services.quizSessions.current, isNotNull);

      await _switchRole(tester);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(app.services.roleSession.hasRole, isFalse);
      expect(app.services.quizSessions.current, isNull);

      await _openTeacherAccess(tester);
      expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
      expect(app.services.roleSession.hasRole, isFalse);
    });

    testWidgets('guru → murid: tidak ada kunci jawaban dan tidak ada sisa state guru', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await _welcome(tester);
      await _enterTeacher(tester);
      await openTab(tester, AppStrings.navQuestions);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(InkWell).first);
      await settleFrames(tester, frames: 8);
      expect(find.byType(TeacherQuestionScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await settleFrames(tester, frames: 8);
      await openTab(tester, AppStrings.navHome);

      await _switchRole(tester);
      expect(find.byType(TeacherQuestionScreen), findsNothing);
      expect(app.services.teacherAccess.status, TeacherAccessStatus.idle);

      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      expect(find.text('Mode Murid'), findsOneWidget);
      expect(find.byType(TeacherQuestionScreen), findsNothing);
      await openTab(tester, AppStrings.navQuestions);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.textContaining('Jawaban dan pembahasan dibuka setelah semua soal selesai'),
        findsOneWidget,
      );
      expect(find.text('Jawaban benar'), findsNothing);
    });

    testWidgets('membatalkan dialog mempertahankan peran', (WidgetTester tester) async {
      final AppHandle app = await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      await tester.tap(find.byTooltip(AppStrings.switchRole));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(AppStrings.switchRoleTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(app.services.roleSession.role, UserRole.student);
      expect(find.byType(AppShell), findsOneWidget);
    });

    testWidgets('berulang kali berganti peran tidak menumpuk AppShell', (
      WidgetTester tester,
    ) async {
      await _welcome(tester);
      for (int i = 0; i < 3; i++) {
        await _tapText(tester, AppStrings.studentCardAction);
        await settleFrames(tester, frames: 6);
        expect(find.byType(AppShell), findsOneWidget);
        await _switchRole(tester);
        expect(find.byType(AppShell), findsNothing);
        expect(find.byType(WelcomeScreen), findsOneWidget);
      }
    });

    testWidgets('tombol kembali Android di Beranda tetap keluar aplikasi, bukan ke sambutan', (
      WidgetTester tester,
    ) async {
      final List<String> calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        MethodCall call,
      ) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(calls, contains('SystemNavigator.pop'));
    });
  });

  group('suara antarmuka pada alur peran', () {
    testWidgets(
      'memilih peran memutar suara konfirmasi; dimatikan lewat tombol suara tidak memutar',
      (WidgetTester tester) async {
        final AppHandle app = await _welcome(tester);
        await tester.tap(find.byTooltip(AppStrings.sfxOn));
        await tester.pump();
        expect(app.services.sfx.enabled, isFalse);
        await _tapText(tester, AppStrings.studentCardAction);
        await settleFrames(tester, frames: 6);
        expect(app.sfx.played, isNot(contains(SfxEvent.roleSelect)));
      },
    );

    testWidgets('suara aktif: peran dipilih memutar roleSelect', (WidgetTester tester) async {
      final AppHandle app = await _welcome(tester);
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      expect(app.sfx.played, contains(SfxEvent.roleSelect));
    });

    testWidgets(
      'aplikasi ke latar belakang menghentikan suara dan tidak memutar ulang saat kembali',
      (WidgetTester tester) async {
        final AppHandle app = await _welcome(tester);
        await app.services.sfx.play(SfxEvent.tap);
        final int playedBefore = app.sfx.played.length;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(app.services.sfx.suspended, isTrue);
        expect(app.sfx.stopCalls, greaterThan(0));
        await app.services.sfx.play(SfxEvent.correct);
        expect(app.sfx.played.length, playedBefore);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(app.services.sfx.suspended, isFalse);
        expect(app.sfx.played.length, playedBefore);
      },
    );

    testWidgets('mesin suara tidak tersedia: aplikasi tetap berjalan normal', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(
        tester,
        home: const RoleGate(),
        sfx: FakeSfxEngineUnavailable(),
      );
      await settleFrames(tester);
      await tester.pump(const Duration(milliseconds: 800));
      await _tapText(tester, AppStrings.studentCardAction);
      await settleFrames(tester, frames: 6);
      expect(app.services.roleSession.role, UserRole.student);
      expect(tester.takeException(), isNull);
    });
  });
}
