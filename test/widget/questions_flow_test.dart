import 'dart:convert';
import 'dart:ui' as ui;

import 'package:app/core/audio/sfx.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/question_bank/data/question_repository.dart';
import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_intro_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_result_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_review_screen.dart';
import 'package:app/features/question_bank/presentation/student/quiz_screen.dart';
import 'package:app/features/question_bank/presentation/teacher/teacher_question_screen.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';

const ui.Size _tall = ui.Size(412, 1800);

MemoryAssetBundle _customBundle({int count = 4, String correct = 'a'}) {
  final MemoryAssetBundle bundle = projectBundle();
  bundle.put(
    'assets/questions/manifest.json',
    questionManifestJson(<Map<String, Object?>>[
      <String, Object?>{'id': 'uji', 'file': 'uji.json', 'questionCount': count},
    ]),
  );
  bundle.put(
    'assets/questions/uji.json',
    questionBankJson(
      id: 'uji',
      title: 'Bank Uji',
      questions: <Map<String, Object?>>[
        for (int i = 1; i <= count; i++) sampleQuestion('u$i', correct: correct),
      ],
    ),
  );
  return bundle;
}

Future<QuestionBank> _bank(AppHandle app, String id) async {
  final QuestionCatalog catalog = await app.services.questions.load();
  return catalog.entries.firstWhere((BankEntryResult e) => e.entry.id == id).bank!;
}

Future<void> _openBank(WidgetTester tester, String title) async {
  await openTab(tester, AppStrings.navQuestions);
  await tester.scrollUntilVisible(find.text(title), 200, scrollable: find.byType(Scrollable).first);
  await tester.pump();
  await tester.tap(find.text(title));
  await settleFrames(tester, frames: 8);
}

Future<void> _startQuiz(WidgetTester tester, String title) async {
  await _openBank(tester, title);
  expect(find.byType(QuizIntroScreen), findsOneWidget);
  await tester.tap(find.text('Mulai Latihan'));
  await settleFrames(tester, frames: 8);
  expect(find.byType(QuizScreen), findsOneWidget);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 150, scrollable: find.byType(Scrollable).first);
  await tester.pump();
}

Future<void> _choose(WidgetTester tester, String optionText) async {
  await tester.tap(find.text(optionText));
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.text('Kirim Jawaban'));
  await tester.pump();
}

Future<void> _next(WidgetTester tester) async {
  final Finder finder = find.text('Soal Berikutnya').evaluate().isNotEmpty
      ? find.text('Soal Berikutnya')
      : find.text('Selesai');
  await tester.tap(finder);
  await tester.pump();
  await settleFrames(tester, frames: 6);
}

Future<void> _answer(WidgetTester tester, String optionText) async {
  await _choose(tester, optionText);
  await _submit(tester);
  await _next(tester);
}

Future<void> _timeout(WidgetTester tester, AppHandle app, {double seconds = 20.5}) async {
  app.clock.advanceSeconds(seconds);
  await tester.pump();
  await settleFrames(tester, frames: 6);
}

Iterable<String> _allTexts(WidgetTester tester) => <String>[
  for (final Text t in tester.widgetList<Text>(find.byType(Text)))
    if (t.data != null) t.data!,
];

void main() {
  setUpAll(loadAppFonts);

  group('daftar bank (murid)', () {
    testWidgets('menampilkan keempat bank dari JSON dengan jumlah soal dan topik', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: _tall);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
      expect(find.text('Bank Soal'), findsWidgets);
      for (final String title in <String>[
        'Gelombang Bunyi',
        'Frekuensi dan Amplitudo',
        'Panjang Gelombang dan Cepat Rambat',
        'Interferensi Bunyi',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.text('10 soal'), findsOneWidget);
      expect(find.text('8 soal'), findsNWidgets(3));
      expect(find.textContaining('Setiap soal punya waktu 20 detik'), findsOneWidget);
    });

    testWidgets(
      'bank rusak ditandai Tidak dapat dibuka dengan detail, bank lain tetap bisa dipakai',
      (WidgetTester tester) async {
        final MemoryAssetBundle bundle = projectBundle();
        final Map<String, Object?> manifest =
            jsonDecode(projectAssets()['assets/questions/manifest.json']! as String)
                as Map<String, Object?>;
        (manifest['banks'] as List<Object?>).add(<String, Object?>{
          'id': 'rusak',
          'file': 'rusak.json',
          'questionCount': 3,
        });
        bundle.put('assets/questions/manifest.json', jsonEncode(manifest));
        bundle.put('assets/questions/rusak.json', '{ini bukan json');
        await pumpApp(tester, size: _tall, bundle: bundle);
        await openTab(tester, AppStrings.navQuestions);

        expect(find.text('Tidak dapat dibuka'), findsOneWidget);
        expect(find.text('rusak'), findsOneWidget);
        expect(find.byIcon(Icons.error_rounded), findsOneWidget);
        await tester.tap(find.text(AppStrings.showDetail));
        await tester.pump();
        expect(find.textContaining('JSON tidak valid'), findsOneWidget);

        await tester.tap(find.text('Gelombang Bunyi'));
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizIntroScreen), findsOneWidget);
        expect(find.text('8 soal'), findsOneWidget);
      },
    );

    testWidgets('manifest rusak: error halaman dengan Coba Lagi', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.put('assets/questions/manifest.json', '{"schemaVersion":1,"banks":"x"}');
      await pumpApp(tester, size: _tall, bundle: bundle);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.text('Soal latihan tidak dapat dimuat'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
    });

    testWidgets('manifest kosong: belum ada soal latihan', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.put('assets/questions/manifest.json', questionManifestJson(<Map<String, Object?>>[]));
      await pumpApp(tester, size: _tall, bundle: bundle);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.text('Belum ada soal latihan'), findsOneWidget);
      expect(find.textContaining('Bank Soal'), findsWidgets);
    });
  });

  group('pengantar kuis', () {
    testWidgets('menampilkan judul, deskripsi, jumlah soal, 20 detik, penilaian, dan suara', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      expect(find.byType(QuizIntroScreen), findsOneWidget);
      expect(find.text(bank.title), findsWidgets);
      expect(find.text(bank.description), findsOneWidget);
      expect(find.text('${bank.questions.length} soal'), findsOneWidget);
      expect(find.text('20 detik'), findsOneWidget);
      expect(find.textContaining('jawaban benar ÷ jumlah soal × 100'), findsOneWidget);
      expect(find.text('Efek suara'), findsOneWidget);
      expect(find.text('Mulai Latihan'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.start'), findsOneWidget);
      expect(find.text('Jawaban benar'), findsNothing);
      expect(find.text('Penjelasan'), findsNothing);
      semantics.dispose();
    });

    testWidgets('durasi mengikuti konfigurasi dan bawaan produksi tetap 20 detik', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      expect(app.services.quizConfig.seconds, 20);
      await _openBank(tester, 'Gelombang Bunyi');
      expect(find.text('20 detik'), findsOneWidget);
    });
  });

  group('kuis murid: soal, jawaban, dan penguncian', () {
    testWidgets('layar soal: nomor, progres, timer 00:20, teks soal, opsi, dan Kirim nonaktif', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _startQuiz(tester, bank.title);
      final Question q = bank.questions.first;

      expect(find.text('SOAL 01 / 08'), findsOneWidget);
      expect(find.text('Sisa waktu: 00:20'), findsOneWidget);
      expect(find.text(q.text), findsOneWidget);
      for (int i = 0; i < 4; i++) {
        expect(find.text(q.options[i].text), findsOneWidget);
      }
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      FilledButton submit() =>
          tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kirim Jawaban'));
      expect(submit().onPressed, isNull);
      expect(find.text('Dipilih'), findsNothing);
      expect(find.bySemanticsIdentifier('quiz.question'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.timer'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.answer.submit'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.answer.option_a'), findsOneWidget);

      await _choose(tester, q.options[2].text);
      expect(find.text('Dipilih'), findsOneWidget);
      expect(submit().onPressed, isNotNull);
      await _choose(tester, q.options[1].text);
      expect(find.text('Dipilih'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets(
      'kuis layar penuh: bilah navigasi tab tidak tersedia selama kuis, hasil, dan tinjauan',
      (WidgetTester tester) async {
        await pumpApp(tester, size: _tall, bundle: _customBundle(count: 1));
        await _openBank(tester, 'Bank Uji');
        expect(find.byType(NavigationBar), findsOneWidget);
        await tester.tap(find.text('Mulai Latihan'));
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await _answer(tester, 'Opsi A');
        expect(find.byType(QuizResultScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await tester.tap(find.text('Tinjau Jawaban'));
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizReviewScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      },
    );

    testWidgets('tombol Mulai Latihan tersemat di atas bilah navigasi dan tidak tertutup', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: const ui.Size(392, 830), bundle: _customBundle());
      await _openBank(tester, 'Bank Uji');
      final Rect start = tester.getRect(find.widgetWithText(FilledButton, 'Mulai Latihan'));
      final Rect nav = tester.getRect(find.byType(NavigationBar));
      expect(start.bottom, lessThanOrEqualTo(nav.top + 0.5));
      expect(start.height, greaterThanOrEqualTo(48));
    });

    testWidgets('timer menghitung mundur dan lamanya mengikuti jam, bukan jumlah frame', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      app.clock.advanceSeconds(3);
      await tester.pump();
      expect(find.text('Sisa waktu: 00:17'), findsOneWidget);
      app.clock.advanceSeconds(12.4);
      await tester.pump();
      expect(find.text('Sisa waktu: 00:05'), findsOneWidget);
      expect(find.text('SOAL 01 / 04'), findsOneWidget);
    });

    testWidgets('kirim jawaban: terkunci, tanpa benar/salah/kunci/penjelasan, timer berhenti', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      await _choose(tester, 'Opsi A');
      await _submit(tester);

      expect(find.textContaining('Jawabanmu sudah tersimpan dan terkunci'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.confirmation'), findsOneWidget);
      expect(find.text('Kirim Jawaban'), findsNothing);
      expect(find.text('Soal Berikutnya'), findsOneWidget);
      for (final String leak in <String>[
        'Benar',
        'Kurang tepat',
        'Salah',
        'Jawaban benar',
        'Penjelasan',
        'Penjelasan u1.',
      ]) {
        expect(find.text(leak), findsNothing, reason: leak);
      }
      expect(find.bySemanticsLabel(RegExp('Penjelasan|Jawaban benar|Kurang tepat')), findsNothing);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      expect(find.byIcon(Icons.cancel_rounded), findsNothing);

      await tester.tap(find.text('Opsi B'));
      await tester.pump();
      expect(find.text('Dipilih'), findsOneWidget);
      final Finder chosen = find.text('Dipilih');
      expect(
        find.descendant(of: find.widgetWithText(Column, 'Opsi A'), matching: chosen),
        findsOneWidget,
      );

      app.clock.advanceSeconds(120);
      await tester.pump();
      expect(find.text('SOAL 01 / 04'), findsOneWidget);
      expect(app.clock.activeTimers, 0);
      semantics.dispose();
    });

    testWidgets('lanjut ke soal berikutnya mereset timer ke 20 detik dan pilihan kosong', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      app.clock.advanceSeconds(7);
      await tester.pump();
      await _answer(tester, 'Opsi A');
      expect(find.text('SOAL 02 / 04'), findsOneWidget);
      expect(find.text('Sisa waktu: 00:20'), findsOneWidget);
      expect(find.text('Dipilih'), findsNothing);
      expect(app.clock.activeTimers, 1);
    });

    testWidgets(
      'habis waktu: ditandai tidak dijawab, pindah otomatis, bunyi waktu habis, tanpa kunci',
      (WidgetTester tester) async {
        final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
        await _startQuiz(tester, 'Bank Uji');
        await _choose(tester, 'Opsi A');
        await _timeout(tester, app);
        expect(find.text('SOAL 02 / 04'), findsOneWidget);
        expect(find.text('Sisa waktu: 00:20'), findsOneWidget);
        expect(app.sfx.played, contains(SfxEvent.timeout));
        expect(find.text('Jawaban benar'), findsNothing);
        expect(find.text('Penjelasan'), findsNothing);
        expect(app.clock.activeTimers, 1);
      },
    );

    testWidgets('soal terakhir habis waktu langsung menuju hasil', (WidgetTester tester) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle(count: 1));
      await _startQuiz(tester, 'Bank Uji');
      await _timeout(tester, app);
      expect(find.byType(QuizResultScreen), findsOneWidget);
      expect(find.text('Tidak dijawab'), findsOneWidget);
      expect(app.clock.activeTimers, 0);
    });

    testWidgets('latar belakang menjeda timer dan sisa waktu dipertahankan saat kembali', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      app.clock.advanceSeconds(6);
      await tester.pump();
      expect(find.text('Sisa waktu: 00:14'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(app.clock.activeTimers, 0);
      final int playedBefore = app.sfx.played.length;
      app.clock.advanceSeconds(300);
      await tester.pump();
      expect(find.text('SOAL 01 / 04'), findsOneWidget);
      expect(find.text('Sisa waktu: 00:14'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(app.clock.activeTimers, 1);
      app.clock.advanceSeconds(4);
      await tester.pump();
      expect(find.text('Sisa waktu: 00:10'), findsOneWidget);
      expect(app.sfx.played.length, playedBefore);
    });

    testWidgets(
      'keluar: dialog konfirmasi, Lanjutkan menahan sesi, Keluar membuang sesi dan timer',
      (WidgetTester tester) async {
        final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
        await _startQuiz(tester, 'Bank Uji');
        await tester.tap(find.byTooltip('Keluar dari latihan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Keluar dari latihan?'), findsOneWidget);
        expect(app.clock.activeTimers, 0);

        await tester.tap(find.text('Lanjutkan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(QuizScreen), findsOneWidget);
        expect(app.clock.activeTimers, 1);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Keluar dari latihan?'), findsOneWidget);
        await tester.tap(find.text('Keluar'));
        await tester.pump();
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizScreen), findsNothing);
        expect(find.byType(QuizIntroScreen), findsOneWidget);
        expect(app.services.quizSessions.current, isNull);
        expect(app.clock.activeTimers, 0);
      },
    );

    testWidgets('tombol Android tidak keluar aplikasi saat kuis berjalan', (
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
      await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls, isNot(contains('SystemNavigator.pop')));
      expect(find.text('Keluar dari latihan?'), findsOneWidget);
    });

    testWidgets('selama kuis tidak ada teks penjelasan atau kunci di mana pun pada pohon widget', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _startQuiz(tester, bank.title);
      for (int i = 0; i < bank.questions.length - 1; i++) {
        final Question q = bank.questions[i];
        final Set<String> texts = _allTexts(tester).toSet();
        for (final Question other in bank.questions) {
          expect(texts.contains(other.explanation), isFalse, reason: other.id);
        }
        expect(texts.contains('Jawaban benar'), isFalse);
        expect(texts.contains('Penjelasan'), isFalse);
        await _choose(tester, q.options[0].text);
        await _submit(tester);
        final Set<String> afterSubmit = _allTexts(tester).toSet();
        for (final Question other in bank.questions) {
          expect(afterSubmit.contains(other.explanation), isFalse, reason: other.id);
        }
        await _next(tester);
      }
    });

    testWidgets('suara mati: kirim dan lanjut tidak memutar apa pun', (WidgetTester tester) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      app.services.sfx.setEnabled(false);
      await _startQuiz(tester, 'Bank Uji');
      await _answer(tester, 'Opsi A');
      await _timeout(tester, app);
      expect(app.sfx.played, isEmpty);
    });
  });

  group('hasil dan tinjauan', () {
    Future<AppHandle> playMixedQuiz(WidgetTester tester) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      await _answer(tester, 'Opsi A');
      await _answer(tester, 'Opsi B');
      await _timeout(tester, app);
      await _answer(tester, 'Opsi A');
      return app;
    }

    testWidgets('hasil: skor 50, benar 2, salah 1, tidak dijawab 1, total 4, bunyi selesai', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await playMixedQuiz(tester);
      expect(find.byType(QuizResultScreen), findsOneWidget);
      expect(find.text('HASIL LATIHAN'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.result.score'), findsOneWidget);
      expect(find.bySemanticsLabel('Nilai: 50'), findsOneWidget);
      expect(find.bySemanticsLabel('Benar: 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Salah: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Tidak dijawab: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Total soal: 4'), findsOneWidget);
      expect(find.bySemanticsIdentifier('quiz.review'), findsOneWidget);
      expect(app.sfx.played, contains(SfxEvent.complete));
      expect(app.clock.activeTimers, 0);
      semantics.dispose();
    });

    testWidgets('hasil tidak membuka kunci jawaban atau pembahasan', (WidgetTester tester) async {
      await playMixedQuiz(tester);
      expect(find.text('Penjelasan'), findsNothing);
      expect(find.text('Jawaban benar'), findsNothing);
      expect(find.textContaining('Penjelasan u'), findsNothing);
    });

    testWidgets(
      'tinjauan: salah menampilkan jawaban murid, kunci, dan penjelasan; bunyi per hasil',
      (WidgetTester tester) async {
        final AppHandle app = await playMixedQuiz(tester);
        await tester.tap(find.text('Tinjau Jawaban'));
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizReviewScreen), findsOneWidget);

        expect(find.text('Soal 2 / 4'), findsOneWidget);
        expect(find.text('Salah'), findsOneWidget);
        expect(find.textContaining('Jawabanmu: Opsi B'), findsOneWidget);
        expect(find.textContaining('Jawaban benar: Opsi A'), findsOneWidget);
        expect(find.text('Penjelasan u2.'), findsOneWidget);
        expect(app.sfx.played.last, SfxEvent.incorrect);

        await tester.tap(find.bySemanticsLabel(RegExp('^Soal 3')).first);
        await tester.pump();
        expect(find.text('Tidak dijawab'), findsWidgets);
        expect(find.textContaining('Jawabanmu:'), findsNothing);
        expect(find.textContaining('Jawaban benar: Opsi A'), findsOneWidget);
        expect(find.text('Penjelasan u3.'), findsOneWidget);
        expect(app.sfx.played.last, SfxEvent.timeout);

        await tester.tap(find.bySemanticsLabel(RegExp('^Soal 1')).first);
        await tester.pump();
        expect(find.text('Benar'), findsNWidgets(2));
        expect(find.textContaining('Jawabanmu: Opsi A'), findsOneWidget);
        expect(app.sfx.played.last, SfxEvent.correct);

        final int count = app.sfx.played.length;
        await tester.tap(find.bySemanticsLabel(RegExp('^Soal 1')).first);
        await tester.pump();
        expect(app.sfx.played.length, count);
      },
    );

    testWidgets('tinjauan memakai Sebelumnya/Berikutnya dan menandai setiap nomor', (
      WidgetTester tester,
    ) async {
      await playMixedQuiz(tester);
      await tester.tap(find.text('Tinjau Jawaban'));
      await settleFrames(tester, frames: 8);
      expect(find.bySemanticsLabel(RegExp('^Soal 1, benar')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Soal 2, salah')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Soal 3, tidak dijawab')), findsOneWidget);
      await tester.tap(find.text('Berikutnya'));
      await tester.pump();
      expect(find.text('Soal 3 / 4'), findsOneWidget);
      await tester.tap(find.text('Sebelumnya'));
      await tester.pump();
      expect(find.text('Soal 2 / 4'), findsOneWidget);
    });

    testWidgets('Ulangi Latihan memulai sesi baru tanpa jawaban lama', (WidgetTester tester) async {
      final AppHandle app = await playMixedQuiz(tester);
      await tester.tap(find.text('Ulangi Latihan'));
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuizScreen), findsOneWidget);
      expect(find.text('SOAL 01 / 04'), findsOneWidget);
      expect(find.text('Sisa waktu: 00:20'), findsOneWidget);
      expect(find.text('Dipilih'), findsNothing);
      expect(app.services.quizSessions.current!.submittedCount, 0);
      expect(app.clock.activeTimers, 1);
    });

    testWidgets('Selesai menutup rangkaian kuis, kembali ke pengantar, dan membuang sesi', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await playMixedQuiz(tester);
      await tester.tap(find.text('Selesai'));
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuizResultScreen), findsNothing);
      expect(find.byType(QuizScreen), findsNothing);
      expect(find.byType(QuizIntroScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(app.services.quizSessions.current, isNull);
    });

    testWidgets('semua benar bernilai 100; semua kosong bernilai 0', (WidgetTester tester) async {
      final AppHandle app = await pumpApp(tester, size: _tall, bundle: _customBundle(count: 2));
      await _startQuiz(tester, 'Bank Uji');
      await _answer(tester, 'Opsi A');
      await _answer(tester, 'Opsi A');
      expect(find.text('100'), findsOneWidget);
      await tester.tap(find.text('Ulangi Latihan'));
      await settleFrames(tester, frames: 8);
      await _timeout(tester, app);
      await _timeout(tester, app);
      expect(find.byType(QuizResultScreen), findsOneWidget);
      expect(find.text('0'), findsWidgets);
    });

    testWidgets('bank asli 8 soal: nilai mengikuti rumus benar / total x 100', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _startQuiz(tester, bank.title);
      int correct = 0;
      for (int i = 0; i < bank.questions.length; i++) {
        final Question q = bank.questions[i];
        if (i < 5) {
          await _answer(tester, q.correctOption.text);
          correct++;
        } else if (i < 7) {
          final AnswerOption wrong = q.options.firstWhere(
            (AnswerOption o) => o.id != q.correctOptionId,
          );
          await _answer(tester, wrong.text);
        } else {
          await _timeout(tester, app);
        }
      }
      expect(find.byType(QuizResultScreen), findsOneWidget);
      final int expected = (correct / bank.questions.length * 100).round();
      expect(expected, 63);
      expect(find.text('$expected'), findsOneWidget);
      expect(app.services.quizSessions.current!.result!.correct, 5);
      expect(app.services.quizSessions.current!.result!.incorrect, 2);
      expect(app.services.quizSessions.current!.result!.unanswered, 1);
    });
  });

  group('responsif dan aksesibilitas kuis', () {
    for (final (ui.Size size, double scale, String name) in <(ui.Size, double, String)>[
      (const ui.Size(320, 568), 2.0, 'ponsel kecil teks 200%'),
      (const ui.Size(412, 915), 1.3, 'ponsel potret teks 130%'),
      (const ui.Size(800, 360), 1.0, 'ponsel lanskap'),
      (const ui.Size(1280, 800), 1.0, 'tablet lebar'),
    ]) {
      testWidgets('pengantar, kuis, hasil, dan tinjauan tanpa overflow ($name)', (
        WidgetTester tester,
      ) async {
        final AppHandle app = await pumpApp(
          tester,
          size: size,
          textScale: scale,
          bundle: _customBundle(count: 2),
        );
        await _openBank(tester, 'Bank Uji');
        expect(tester.takeException(), isNull);
        await _reveal(tester, find.text('Mulai Latihan'));
        await tester.tap(find.text('Mulai Latihan'));
        await settleFrames(tester, frames: 8);
        expect(tester.takeException(), isNull);
        await _reveal(tester, find.text('Opsi A'));
        await tester.tap(find.text('Opsi A'));
        await tester.pump();
        await _reveal(tester, find.text('Kirim Jawaban'));
        await tester.tap(find.text('Kirim Jawaban'));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _reveal(tester, find.text('Soal Berikutnya'));
        await tester.tap(find.text('Soal Berikutnya'));
        await settleFrames(tester, frames: 6);
        await _timeout(tester, app);
        expect(find.byType(QuizResultScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _reveal(tester, find.text('Tinjau Jawaban'));
        await tester.tap(find.text('Tinjau Jawaban'));
        await settleFrames(tester, frames: 8);
        expect(find.byType(QuizReviewScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('target sentuh opsi, Kirim, dan Lanjut minimal 48 dp', (WidgetTester tester) async {
      await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      for (final String option in <String>['Opsi A', 'Opsi B', 'Opsi C']) {
        expect(
          tester
              .getSize(find.ancestor(of: find.text(option), matching: find.byType(InkWell)).first)
              .height,
          greaterThanOrEqualTo(48),
        );
      }
      expect(
        tester.getSize(find.widgetWithText(FilledButton, 'Kirim Jawaban')).height,
        greaterThanOrEqualTo(48),
      );
      await _choose(tester, 'Opsi A');
      await _submit(tester);
      expect(
        tester.getSize(find.widgetWithText(FilledButton, 'Soal Berikutnya')).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('pengumuman pembaca layar: progres soal dan konfirmasi memakai liveRegion', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpApp(tester, size: _tall, bundle: _customBundle());
      await _startQuiz(tester, 'Bank Uji');
      final SemanticsNode progress = tester.getSemantics(find.bySemanticsLabel('Soal 1 dari 4'));
      expect(progress.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      await _choose(tester, 'Opsi A');
      await _submit(tester);
      final SemanticsNode confirmation = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Jawabanmu sudah tersimpan')),
      );
      expect(confirmation.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      semantics.dispose();
    });
  });

  group('penampil soal guru', () {
    testWidgets('guru langsung melihat kunci dan pembahasan, tanpa timer, skor, atau sesi', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall, role: UserRole.teacher);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      expect(find.byType(TeacherQuestionScreen), findsOneWidget);
      expect(find.byType(QuizIntroScreen), findsNothing);

      final Question q = bank.questions.first;
      expect(find.text('Soal 1 / 8'), findsOneWidget);
      expect(find.text(q.text), findsOneWidget);
      expect(find.text('Jawaban benar'), findsWidgets);
      expect(find.text(q.correctOption.text), findsWidgets);
      expect(find.text(q.explanation), findsOneWidget);
      expect(find.text('Penjelasan'), findsOneWidget);
      expect(find.bySemanticsIdentifier('teacher.question'), findsOneWidget);
      expect(find.bySemanticsIdentifier('teacher.correct_answer'), findsOneWidget);
      expect(find.bySemanticsIdentifier('teacher.explanation'), findsOneWidget);

      expect(find.textContaining('Sisa waktu'), findsNothing);
      expect(find.text('Mulai Latihan'), findsNothing);
      expect(find.text('Kirim Jawaban'), findsNothing);
      expect(find.text('Nilai'), findsNothing);
      expect(find.text('HASIL LATIHAN'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(app.services.quizSessions.current, isNull);
      expect(app.clock.activeTimers, 0);
      expect(app.sfx.played.where((SfxEvent e) => e != SfxEvent.intro), isEmpty);
      semantics.dispose();
    });

    testWidgets('setiap soal pada bank asli menampilkan kunci dan penjelasan yang benar', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall, role: UserRole.teacher);
      final QuestionBank bank = await _bank(app, 'frekuensi-amplitudo');
      await _openBank(tester, bank.title);
      for (int i = 0; i < bank.questions.length; i++) {
        final Question q = bank.questions[i];
        expect(find.text('Soal ${i + 1} / ${bank.questions.length}'), findsOneWidget);
        expect(find.text(q.text), findsOneWidget);
        expect(find.text(q.explanation), findsOneWidget);
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('teacher.correct_answer'),
            matching: find.text(q.correctOption.text),
          ),
          findsOneWidget,
          reason: q.id,
        );
        if (i < bank.questions.length - 1) {
          await tester.ensureVisible(find.text('Berikutnya'));
          await tester.tap(find.text('Berikutnya'));
          await tester.pump();
        }
      }
      expect(find.text('Soal 10 / 10'), findsOneWidget);
      final FilledButton next = tester.widget<FilledButton>(
        find.ancestor(of: find.text('Berikutnya'), matching: find.byType(FilledButton)),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets('navigasi Sebelumnya, Berikutnya, dan grid nomor soal melompat langsung', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall, role: UserRole.teacher);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      FilledButton button(String label) => tester.widget<FilledButton>(
        find.ancestor(of: find.text(label), matching: find.byType(FilledButton)),
      );
      expect(button('Sebelumnya').onPressed, isNull);
      await tester.tap(find.text('Berikutnya'));
      await tester.pump();
      expect(find.text('Soal 2 / 8'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('^Soal 6')).first);
      await tester.pump();
      expect(find.text('Soal 6 / 8'), findsOneWidget);
      expect(find.text(bank.questions[5].explanation), findsOneWidget);
      await tester.tap(find.text('Sebelumnya'));
      await tester.pump();
      expect(find.text('Soal 5 / 8'), findsOneWidget);
    });

    testWidgets('grid guru tidak menandai benar/salah/dijawab karena tidak ada jawaban murid', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall, role: UserRole.teacher);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      expect(
        find.bySemanticsLabel(RegExp(r'^Soal \d+, (benar|salah|tidak dijawab)')),
        findsNothing,
      );
      expect(find.byIcon(Icons.remove_rounded), findsNothing);
      semantics.dispose();
    });

    testWidgets('daftar bank guru menjelaskan mode guru dan tidak menyebut waktu atau nilai', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: _tall, role: UserRole.teacher);
      await openTab(tester, AppStrings.navQuestions);
      expect(
        find.textContaining('Mode guru: kunci jawaban dan pembahasan langsung ditampilkan'),
        findsOneWidget,
      );
      expect(find.textContaining('Setiap soal punya waktu'), findsNothing);
    });

    testWidgets('teks panjang dan layar kecil tanpa overflow pada penampil guru', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(
        tester,
        size: const ui.Size(320, 568),
        textScale: 2.0,
        role: UserRole.teacher,
      );
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await openTab(tester, AppStrings.navQuestions);
      await tester.scrollUntilVisible(
        find.text(bank.title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(bank.title));
      await settleFrames(tester, frames: 8);
      expect(find.byType(TeacherQuestionScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
