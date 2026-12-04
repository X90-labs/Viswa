import 'dart:async';

import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:app/features/question_bank/domain/quiz_models.dart';
import 'package:app/features/question_bank/state/quiz_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_clock.dart';
import '../helpers/memory_asset_bundle.dart';

bool _noAssets(String path) => false;

QuestionBank _bank({int count = 3}) => QuestionDataParser.parseBank(
  questionBankJson(
    questions: <Map<String, Object?>>[
      for (int i = 1; i <= count; i++)
        sampleQuestion('q$i', correct: <String>['a', 'b', 'c'][(i - 1) % 3]),
    ],
  ),
  assetExists: _noAssets,
);

class _Rig {
  _Rig({int count = 3, QuizConfig? config}) : clock = FakeClock(), bank = _bank(count: count) {
    session = QuizSession(
      bank: bank,
      config: config ?? const QuizConfig(timeoutNotice: Duration.zero),
      clock: clock,
    );
    events = <QuizEvent>[];
    subscription = session.events.listen(events.add);
  }

  final FakeClock clock;
  final QuestionBank bank;
  late final QuizSession session;
  late final List<QuizEvent> events;
  late final StreamSubscription<QuizEvent> subscription;

  void dispose() {
    unawaited(subscription.cancel());
    session.dispose();
  }
}

void main() {
  group('QuizConfig', () {
    test('bawaan 20 detik per soal', () {
      expect(const QuizConfig().perQuestion, const Duration(seconds: 20));
      expect(const QuizConfig().seconds, 20);
      expect(QuizConfig.defaultSeconds, 20);
    });

    test('dapat dikonfigurasi dan nilai di luar rentang kembali ke bawaan', () {
      expect(QuizConfig.fromSeconds(2).seconds, 2);
      expect(QuizConfig.fromSeconds(0).seconds, 20);
      expect(QuizConfig.fromSeconds(-5).seconds, 20);
      expect(QuizConfig.fromSeconds(QuizConfig.maxSeconds + 1).seconds, 20);
      expect(QuizConfig.fromEnvironment().seconds, 20);
    });
  });

  group('QuizScoring', () {
    test('nilai = benar / total x 100; tidak dijawab dihitung salah', () {
      final QuestionBank bank = _bank(count: 4);
      final QuizResult result = QuizScoring.evaluate(bank, <String, String>{
        'q1': 'a',
        'q2': 'b',
        'q3': 'a',
      });
      expect(result.total, 4);
      expect(result.correct, 2);
      expect(result.incorrect, 1);
      expect(result.unanswered, 1);
      expect(result.score, 50);
      expect(result.roundedScore, 50);
      expect(result.items.map((QuizReviewItem i) => i.outcome), <QuizOutcome>[
        QuizOutcome.correct,
        QuizOutcome.correct,
        QuizOutcome.incorrect,
        QuizOutcome.unanswered,
      ]);
    });

    test('contoh 8 benar, 1 salah, 1 tidak dijawab dari 10 soal bernilai 80', () {
      final QuestionBank bank = _bank(count: 10);
      final Map<String, String> answers = <String, String>{
        for (int i = 1; i <= 8; i++) 'q$i': bank.questions[i - 1].correctOptionId,
        'q9': 'zzz',
      };
      final QuizResult result = QuizScoring.evaluate(bank, answers);
      expect(result.correct, 8);
      expect(result.incorrect, 1);
      expect(result.unanswered, 1);
      expect(result.roundedScore, 80);
    });

    test('pembulatan: 7 dari 9 bernilai 78 dan tanpa jawaban bernilai 0', () {
      final QuizResult seven = QuizScoring.evaluate(_bank(count: 9), <String, String>{
        for (int i = 1; i <= 7; i++) 'q$i': _bank(count: 9).questions[i - 1].correctOptionId,
      });
      expect(seven.score, closeTo(77.78, 0.01));
      expect(seven.roundedScore, 78);
      expect(QuizScoring.evaluate(_bank(), <String, String>{}).roundedScore, 0);
    });

    test('tinjauan memuat jawaban murid, kunci, dan hanya yang perlu ditinjau', () {
      final QuizResult result = QuizScoring.evaluate(_bank(), <String, String>{
        'q1': 'b',
        'q2': 'b',
      });
      expect(result.items.first.selectedOption!.id, 'b');
      expect(result.items.first.correctOption.id, 'a');
      expect(result.items[2].selectedOption, isNull);
      expect(result.needsReview.map((QuizReviewItem i) => i.number), <int>[1, 3]);
    });
  });

  group('QuizSession: alur dan penguncian jawaban', () {
    test('mulai dari ready; tampilan soal tidak membawa kunci jawaban', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      expect(rig.session.phase, QuizPhase.ready);
      expect(rig.session.currentView, isNull);
      expect(rig.session.result, isNull);
      rig.session.start();
      expect(rig.session.phase, QuizPhase.answering);
      expect(rig.session.currentView!.number, 1);
      expect(rig.session.currentView!.total, 3);
      expect(rig.session.currentView!.options, hasLength(3));
      rig.session.start();
      expect(rig.clock.activeTimers, 1);
    });

    test('submit membutuhkan pilihan, mengunci jawaban, dan tidak dapat diulang', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      expect(rig.session.canSubmit, isFalse);
      expect(rig.session.submit(), isFalse);

      rig.session.select('a');
      rig.session.select('b');
      expect(rig.session.selectedOptionId, 'b');
      expect(rig.session.submit(), isTrue);
      expect(rig.session.phase, QuizPhase.submitted);
      expect(rig.session.submit(), isFalse);
      expect(rig.session.submittedCount, 1);

      rig.session.select('c');
      expect(rig.session.selectedOptionId, 'b');
      expect(rig.events.where((QuizEvent e) => e == QuizEvent.submitted), hasLength(1));
    });

    test('submit menghentikan timer soal itu dan tidak ada hasil sebelum selesai', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      rig.clock.advanceSeconds(5);
      rig.session.select('a');
      rig.session.submit();
      expect(rig.session.hasTimer, isFalse);
      expect(rig.clock.activeTimers, 0);
      rig.clock.advanceSeconds(60);
      expect(rig.session.phase, QuizPhase.submitted);
      expect(rig.session.result, isNull);
    });

    test('next hanya berlaku setelah submit; soal terakhir menghasilkan hasil', () {
      final _Rig rig = _Rig(count: 2);
      addTearDown(rig.dispose);
      rig.session.start();
      rig.session.next();
      expect(rig.session.index, 0);

      rig.session.select('a');
      rig.session.submit();
      rig.session.next();
      expect(rig.session.index, 1);
      expect(rig.session.phase, QuizPhase.answering);
      expect(rig.session.selectedOptionId, isNull);
      expect(rig.session.isLast, isTrue);

      rig.session.select('a');
      rig.session.submit();
      rig.session.next();
      expect(rig.session.phase, QuizPhase.completed);
      expect(rig.session.result!.total, 2);
      expect(rig.session.currentView, isNull);
      expect(rig.clock.activeTimers, 0);
      expect(rig.events.last, QuizEvent.completed);
    });

    test('opsi yang bukan milik soal ditolak', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      expect(() => rig.session.select('z'), throwsArgumentError);
    });

    test('alur penuh menghasilkan skor, status per soal, dan tinjauan yang benar', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      rig.session.select('a');
      rig.session.submit();
      rig.session.next();
      rig.session.select('a');
      rig.session.submit();
      rig.session.next();
      rig.clock.advanceSeconds(20);
      expect(rig.session.phase, QuizPhase.completed);
      final QuizResult result = rig.session.result!;
      expect(result.correct, 1);
      expect(result.incorrect, 1);
      expect(result.unanswered, 1);
      expect(result.roundedScore, 33);
    });
  });

  group('QuizSession: timer', () {
    test('menghitung mundur dari 20 detik dan melaporkan detik yang tersisa', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      expect(rig.session.remainingSeconds.value, 20);
      rig.clock.advanceSeconds(1);
      expect(rig.session.remainingSeconds.value, 19);
      rig.clock.advanceSeconds(9.5);
      expect(rig.session.remainingSeconds.value, 10);
      expect(rig.session.remaining.inMilliseconds, closeTo(9500, 1));
      expect(rig.session.remainingFraction, closeTo(0.475, 0.001));
    });

    test('habis waktu: ditandai tidak dijawab, otomatis ke soal berikutnya, kunci tak terbuka', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      rig.session.select('a');
      rig.clock.advanceSeconds(20.2);
      expect(rig.session.index, 1);
      expect(rig.session.phase, QuizPhase.answering);
      expect(rig.session.submittedCount, 0);
      expect(rig.events, <QuizEvent>[QuizEvent.started, QuizEvent.timedOut, QuizEvent.advanced]);
      expect(rig.session.result, isNull);
      expect(rig.session.remainingSeconds.value, 20);
    });

    test('pilihan yang belum dikirim saat waktu habis dihitung tidak dijawab', () {
      final _Rig rig = _Rig(count: 1);
      addTearDown(rig.dispose);
      rig.session.start();
      rig.session.select('a');
      rig.clock.advanceSeconds(21);
      expect(rig.session.phase, QuizPhase.completed);
      expect(rig.session.result!.unanswered, 1);
      expect(rig.session.result!.correct, 0);
    });

    test('soal terakhir yang habis waktu langsung menuju hasil', () {
      final _Rig rig = _Rig(count: 2);
      addTearDown(rig.dispose);
      rig.session.start();
      rig.clock.advanceSeconds(20.2);
      expect(rig.session.index, 1);
      rig.clock.advanceSeconds(20.2);
      expect(rig.session.phase, QuizPhase.completed);
      expect(rig.session.result!.unanswered, 2);
      expect(rig.session.result!.roundedScore, 0);
      expect(rig.clock.activeTimers, 0);
    });

    test('jeda notifikasi habis waktu ditahan sesuai konfigurasi sebelum pindah', () {
      final _Rig rig = _Rig(
        config: const QuizConfig(
          perQuestion: Duration(seconds: 2),
          timeoutNotice: Duration(milliseconds: 1400),
        ),
      );
      addTearDown(rig.dispose);
      rig.session.start();
      rig.clock.advanceSeconds(2.2);
      expect(rig.session.phase, QuizPhase.timedOut);
      expect(rig.session.index, 0);
      rig.clock.advanceSeconds(1);
      expect(rig.session.phase, QuizPhase.timedOut);
      rig.clock.advanceSeconds(0.6);
      expect(rig.session.phase, QuizPhase.answering);
      expect(rig.session.index, 1);
    });

    test('tidak pernah ada lebih dari satu timer aktif', () {
      final _Rig rig = _Rig(count: 3);
      addTearDown(rig.dispose);
      rig.session.start();
      expect(rig.clock.activeTimers, 1);
      rig.session.pause();
      rig.session.pause();
      rig.session.resume();
      rig.session.resume();
      expect(rig.clock.activeTimers, 1);
      rig.session.select('a');
      rig.session.submit();
      expect(rig.clock.activeTimers, 0);
      rig.session.next();
      expect(rig.clock.activeTimers, 1);
    });

    test('jeda menyimpan sisa waktu dan tidak menghabiskannya di latar belakang', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      rig.clock.advanceSeconds(8);
      rig.session.pause();
      expect(rig.session.isPaused, isTrue);
      expect(rig.clock.activeTimers, 0);
      rig.clock.advanceSeconds(600);
      expect(rig.session.phase, QuizPhase.answering);
      expect(rig.session.index, 0);

      rig.session.resume();
      expect(rig.session.isPaused, isFalse);
      rig.clock.advanceSeconds(1);
      expect(rig.session.remainingSeconds.value, 11);
      rig.clock.advanceSeconds(11.5);
      expect(rig.session.index, 1);
    });

    test('dispose membatalkan timer dan callback susulan tidak mengubah apa pun', () {
      final _Rig rig = _Rig();
      rig.session.start();
      int notifications = 0;
      rig.session.addListener(() => notifications++);
      rig.session.dispose();
      expect(rig.clock.activeTimers, 0);
      rig.clock.advanceSeconds(100);
      expect(notifications, 0);
      rig.session.dispose();
      unawaited(rig.subscription.cancel());
    });

    test('hasil dan skor tidak tersedia selama sesi berjalan', () {
      final _Rig rig = _Rig();
      addTearDown(rig.dispose);
      rig.session.start();
      rig.session.select('a');
      rig.session.submit();
      expect(rig.session.result, isNull);
      rig.session.next();
      expect(rig.session.result, isNull);
    });
  });

  group('QuizSessions (hanya sesi aktif di memori)', () {
    test('begin membuang sesi sebelumnya; end dan clear membersihkan timer', () {
      final FakeClock clock = FakeClock();
      final QuizSessions sessions = QuizSessions(
        config: const QuizConfig(timeoutNotice: Duration.zero),
        clock: clock,
      );
      final QuizSession first = sessions.begin(_bank())..start();
      expect(clock.activeTimers, 1);
      final QuizSession second = sessions.begin(_bank())..start();
      expect(identical(first, second), isFalse);
      expect(clock.activeTimers, 1);
      expect(identical(sessions.current, second), isTrue);
      sessions.clear();
      expect(sessions.current, isNull);
      expect(clock.activeTimers, 0);
    });
  });
}
