import 'dart:convert';

import 'package:app/core/asset_catalog.dart';
import 'package:app/core/data_validation.dart';
import 'package:app/features/question_bank/data/question_repository.dart';
import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:app/features/question_bank/state/question_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_asset_bundle.dart';

bool _noAssets(String path) => false;

DataValidationException _failure(void Function() body) {
  try {
    body();
  } on DataValidationException catch (error) {
    return error;
  }
  fail('seharusnya melempar DataValidationException');
}

String _issues(DataValidationException error) => error.issues.map((DataIssue i) => '$i').join('\n');

void main() {
  group('parseBank: data valid', () {
    test('memetakan semua kolom soal dan opsi', () {
      final QuestionBank bank = QuestionDataParser.parseBank(
        questionBankJson(
          questions: <Map<String, Object?>>[
            sampleQuestion('q1', difficulty: 'hard', image: 'assets/questions/img/q1.png'),
          ],
        ),
        assetExists: (String path) => path == 'assets/questions/img/q1.png',
      );
      expect(bank.id, 'bank-a');
      expect(bank.title, 'Bank A');
      expect(bank.questions.single.difficulty, Difficulty.hard);
      expect(bank.questions.single.type, QuestionType.singleChoice);
      expect(bank.questions.single.image, 'assets/questions/img/q1.png');
      expect(bank.questions.single.options.map((AnswerOption o) => o.id), <String>['a', 'b', 'c']);
      expect(bank.questions.single.correctOption.text, 'Opsi B');
      expect(bank.topics, <String>['frekuensi']);
    });

    test('gambar opsional dan deskripsi opsional', () {
      final QuestionBank bank = QuestionDataParser.parseBank(
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'id': 'x',
          'title': 'X',
          'questions': <Object?>[sampleQuestion('q1')],
        }),
        assetExists: _noAssets,
      );
      expect(bank.description, '');
      expect(bank.questions.single.image, isNull);
    });
  });

  group('parseBank: data rusak menghasilkan error terkendali', () {
    test('JSON tidak valid', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank('{bukan json', assetExists: _noAssets),
      );
      expect(_issues(error), contains('JSON tidak valid'));
    });

    test('akar bukan objek', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank('[1,2,3]', assetExists: _noAssets),
      );
      expect(_issues(error), contains('akar JSON harus berupa objek'));
    });

    test('versi skema tidak didukung', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(schemaVersion: 2),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('schemaVersion'));
    });

    test('daftar soal kosong atau hilang', () {
      expect(
        _issues(
          _failure(
            () => QuestionDataParser.parseBank(
              questionBankJson(questions: <Map<String, Object?>>[]),
              assetExists: _noAssets,
            ),
          ),
        ),
        contains('minimal satu soal'),
      );
      expect(
        _issues(
          _failure(
            () => QuestionDataParser.parseBank(
              jsonEncode(<String, Object?>{'schemaVersion': 1, 'id': 'a', 'title': 'b'}),
              assetExists: _noAssets,
            ),
          ),
        ),
        contains('questions'),
      );
    });

    test('ID soal tidak unik', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(
            questions: <Map<String, Object?>>[sampleQuestion('q1'), sampleQuestion('q1')],
          ),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('tidak unik'));
      expect(_issues(error), contains('questions[1].id'));
    });

    test('daftar opsi kurang dari dua', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(
            questions: <Map<String, Object?>>[
              sampleQuestion(
                'q1',
                options: <Map<String, String>>[
                  <String, String>{'id': 'a', 'text': 'Satu-satunya'},
                ],
                correct: 'a',
              ),
            ],
          ),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('minimal dua opsi'));
    });

    test('ID opsi tidak unik', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(
            questions: <Map<String, Object?>>[
              sampleQuestion(
                'q1',
                options: <Map<String, String>>[
                  <String, String>{'id': 'a', 'text': 'A'},
                  <String, String>{'id': 'a', 'text': 'A lagi'},
                ],
                correct: 'a',
              ),
            ],
          ),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('id opsi "a" tidak unik'));
    });

    test('correctOptionId merujuk opsi yang tidak ada', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(questions: <Map<String, Object?>>[sampleQuestion('q1', correct: 'z')]),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('correctOptionId'));
      expect(_issues(error), contains('merujuk opsi yang tidak ada: z'));
    });

    test('tipe soal dan tingkat kesulitan tidak didukung', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(
            questions: <Map<String, Object?>>[
              sampleQuestion('q1', type: 'essay'),
              sampleQuestion('q2', difficulty: 'ekstrem'),
            ],
          ),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('tipe tidak didukung: essay'));
      expect(_issues(error), contains('harus easy, medium, atau hard: ekstrem'));
    });

    test('referensi gambar yang tidak ada ditolak, yang ada diterima', () {
      final String json = questionBankJson(
        questions: <Map<String, Object?>>[
          sampleQuestion('q1', image: 'assets/questions/img/hilang.png'),
        ],
      );
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(json, assetExists: _noAssets),
      );
      expect(_issues(error), contains('referensi gambar tidak ditemukan'));

      final QuestionBank ok = QuestionDataParser.parseBank(json, assetExists: (String p) => true);
      expect(ok.questions.single.image, 'assets/questions/img/hilang.png');
    });

    test('teks soal, penjelasan, dan topik wajib terisi', () {
      final Map<String, Object?> broken = sampleQuestion('q1')
        ..['text'] = '  '
        ..remove('explanation')
        ..['topic'] = 5;
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(questions: <Map<String, Object?>>[broken]),
          assetExists: _noAssets,
        ),
      );
      expect(_issues(error), contains('questions[0].text'));
      expect(_issues(error), contains('questions[0].explanation'));
      expect(_issues(error), contains('questions[0].topic'));
    });

    test('semua masalah dikumpulkan sekaligus dengan lokasi yang jelas', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseBank(
          questionBankJson(
            questions: <Map<String, Object?>>[
              sampleQuestion('q1', correct: 'z'),
              sampleQuestion('q1', type: 'essay'),
            ],
          ),
          assetExists: _noAssets,
        ),
      );
      expect(error.issues.length, greaterThanOrEqualTo(3));
      expect(error.detail, contains('•'));
      expect(error.summary, contains('masalah'));
    });
  });

  group('parseManifest', () {
    test('manifest valid', () {
      final QuestionManifest manifest = QuestionDataParser.parseManifest(
        questionManifestJson(<Map<String, Object?>>[
          <String, Object?>{'id': 'a', 'file': 'a.json', 'questionCount': 10},
          <String, Object?>{'id': 'b', 'file': 'b-2.json', 'questionCount': 0},
        ]),
      );
      expect(manifest.banks.map((ManifestEntry e) => e.id), <String>['a', 'b']);
      expect(manifest.banks.first.questionCount, 10);
    });

    test('ID bank ganda, nama berkas berbahaya, dan jumlah soal tidak valid', () {
      final DataValidationException error = _failure(
        () => QuestionDataParser.parseManifest(
          questionManifestJson(<Map<String, Object?>>[
            <String, Object?>{'id': 'a', 'file': 'a.json', 'questionCount': 1},
            <String, Object?>{'id': 'a', 'file': '../rahasia.json', 'questionCount': 1},
            <String, Object?>{'id': 'c', 'file': 'sub/c.json', 'questionCount': 1},
            <String, Object?>{'id': 'd', 'file': 'd.txt', 'questionCount': 1},
            <String, Object?>{'id': 'e', 'file': 'e.json', 'questionCount': -1},
            <String, Object?>{'id': 'f', 'file': 'f.json', 'questionCount': '3'},
          ]),
        ),
      );
      final String text = _issues(error);
      expect(text, contains('id "a" sudah dipakai'));
      expect(text, contains('../rahasia.json'));
      expect(text, contains('sub/c.json'));
      expect(text, contains('d.txt'));
      expect(text, contains('banks[4].questionCount'));
      expect(text, contains('banks[5].questionCount'));
    });

    test('JSON rusak, skema salah, dan banks hilang', () {
      expect(
        _issues(_failure(() => QuestionDataParser.parseManifest('xx'))),
        contains('JSON tidak valid'),
      );
      expect(
        _issues(_failure(() => QuestionDataParser.parseManifest('{"schemaVersion":3,"banks":[]}'))),
        contains('schemaVersion'),
      );
      expect(
        _issues(_failure(() => QuestionDataParser.parseManifest('{"schemaVersion":1}'))),
        contains('banks'),
      );
    });
  });

  group('QuestionRepository', () {
    MemoryAssetBundle bundle(Map<String, Object> extra) => MemoryAssetBundle(<String, Object>{
      'assets/questions/manifest.json': questionManifestJson(<Map<String, Object?>>[
        <String, Object?>{'id': 'ok', 'file': 'ok.json', 'questionCount': 2},
        <String, Object?>{'id': 'rusak', 'file': 'rusak.json', 'questionCount': 1},
        <String, Object?>{'id': 'hilang', 'file': 'hilang.json', 'questionCount': 1},
        <String, Object?>{'id': 'jumlah', 'file': 'jumlah.json', 'questionCount': 5},
        <String, Object?>{'id': 'id-lain', 'file': 'idlain.json', 'questionCount': 2},
      ]),
      'assets/questions/ok.json': questionBankJson(id: 'ok', title: 'Bank OK'),
      'assets/questions/rusak.json': '{ini bukan json',
      'assets/questions/jumlah.json': questionBankJson(id: 'jumlah'),
      'assets/questions/idlain.json': questionBankJson(id: 'berbeda'),
      ...extra,
    });

    test('bank rusak ditandai tidak dapat dibuka sementara bank lain tetap bisa dipakai', () async {
      final MemoryAssetBundle b = bundle(<String, Object>{});
      final QuestionRepository repository = QuestionRepository(b, _catalog(b));
      final QuestionCatalog catalog = await repository.load();

      expect(catalog.entries.length, 5);
      expect(catalog.openableCount, 1);
      final BankEntryResult ok = catalog.entries.firstWhere(
        (BankEntryResult e) => e.entry.id == 'ok',
      );
      expect(ok.isOpenable, isTrue);
      expect(ok.bank!.title, 'Bank OK');

      final BankEntryResult broken = catalog.entries.firstWhere(
        (BankEntryResult e) => e.entry.id == 'rusak',
      );
      expect(broken.isOpenable, isFalse);
      expect(broken.detail, contains('JSON tidak valid'));

      final BankEntryResult missing = catalog.entries.firstWhere(
        (BankEntryResult e) => e.entry.id == 'hilang',
      );
      expect(missing.isOpenable, isFalse);
      expect(missing.detail, contains('tidak dapat dibaca'));
    });

    test('jumlah soal dan ID yang tidak sesuai manifest membuat bank tidak dapat dibuka', () async {
      final MemoryAssetBundle b = bundle(<String, Object>{});
      final QuestionCatalog catalog = await QuestionRepository(b, _catalog(b)).load();
      final BankEntryResult count = catalog.entries.firstWhere(
        (BankEntryResult e) => e.entry.id == 'jumlah',
      );
      expect(count.isOpenable, isFalse);
      expect(count.detail, contains('manifest menyatakan 5 soal tetapi berkas berisi 2'));
      final BankEntryResult id = catalog.entries.firstWhere(
        (BankEntryResult e) => e.entry.id == 'id-lain',
      );
      expect(id.isOpenable, isFalse);
      expect(id.detail, contains('manifest menyatakan "id-lain" tetapi berkas berisi "berbeda"'));
    });

    test('referensi gambar divalidasi terhadap aset yang ada', () async {
      final MemoryAssetBundle b = MemoryAssetBundle(<String, Object>{
        'assets/questions/manifest.json': questionManifestJson(<Map<String, Object?>>[
          <String, Object?>{'id': 'g', 'file': 'g.json', 'questionCount': 1},
        ]),
        'assets/questions/g.json': questionBankJson(
          id: 'g',
          questions: <Map<String, Object?>>[
            sampleQuestion('q1', image: 'assets/questions/img/q1.png'),
          ],
        ),
      });
      QuestionCatalog catalog = await QuestionRepository(b, _catalog(b)).load();
      expect(catalog.entries.single.isOpenable, isFalse);
      expect(catalog.entries.single.detail, contains('referensi gambar tidak ditemukan'));

      b.put('assets/questions/img/q1.png', kTinyPng);
      catalog = await QuestionRepository(b, _catalog(b)).load();
      expect(catalog.entries.single.isOpenable, isTrue);
    });

    test('manifest yang rusak melempar error terkendali untuk seluruh halaman', () async {
      final MemoryAssetBundle b = MemoryAssetBundle(<String, Object>{
        'assets/questions/manifest.json': '{"schemaVersion":1,"banks":"bukan daftar"}',
      });
      await expectLater(
        QuestionRepository(b, _catalog(b)).load(),
        throwsA(isA<DataValidationException>()),
      );
    });

    test(
      'manifest hilang melempar error, dan hasil sukses di-cache tetapi kegagalan tidak',
      () async {
        final MemoryAssetBundle b = MemoryAssetBundle(<String, Object>{});
        final QuestionRepository repository = QuestionRepository(b, _catalog(b));
        await expectLater(repository.load(), throwsA(anything));

        b.put('assets/questions/manifest.json', questionManifestJson(<Map<String, Object?>>[]));
        final QuestionCatalog first = await repository.load();
        final QuestionCatalog second = await repository.load();
        expect(first.entries, isEmpty);
        expect(identical(first, second), isTrue);
        final QuestionCatalog refreshed = await repository.load(refresh: true);
        expect(identical(first, refreshed), isFalse);
      },
    );
  });

  group('QuestionSession (memori saja)', () {
    QuestionBank bank() => QuestionDataParser.parseBank(
      questionBankJson(
        questions: <Map<String, Object?>>[
          sampleQuestion('q1'),
          sampleQuestion('q2', correct: 'a'),
          sampleQuestion('q3', correct: 'c'),
        ],
      ),
      assetExists: _noAssets,
    );

    test('memilih jawaban belum memeriksa, dan Periksa hanya aktif setelah memilih', () {
      final QuestionSession s = QuestionSession(bank());
      addTearDown(s.dispose);
      expect(s.canCheck, isFalse);
      s.check();
      expect(s.isChecked(s.current), isFalse);

      s.select('a');
      expect(s.canCheck, isTrue);
      expect(s.progressOf(s.current), AnswerProgress.selected);
      expect(s.isCorrect(s.current), isNull);
    });

    test('setelah diperiksa jawaban terkunci dan status benar/salah tersedia', () {
      final QuestionSession s = QuestionSession(bank());
      addTearDown(s.dispose);
      s.select('a');
      s.check();
      expect(s.progressOf(s.current), AnswerProgress.checked);
      expect(s.isCorrect(s.current), isFalse);
      s.select('b');
      expect(s.selectedFor(s.current), 'a');
      expect(s.canCheck, isFalse);

      s.retry();
      expect(s.progressOf(s.current), AnswerProgress.unanswered);
      s.select('b');
      s.check();
      expect(s.isCorrect(s.current), isTrue);
    });

    test('opsi yang bukan milik soal ditolak', () {
      final QuestionSession s = QuestionSession(bank());
      addTearDown(s.dispose);
      expect(() => s.select('z'), throwsArgumentError);
      expect(s.selectedFor(s.current), isNull);
    });

    test('navigasi sebelumnya, berikutnya, dan lompat langsung dengan batas yang aman', () {
      final QuestionSession s = QuestionSession(bank());
      addTearDown(s.dispose);
      expect(s.hasPrevious, isFalse);
      s.previous();
      expect(s.index, 0);
      s.next();
      s.next();
      expect(s.index, 2);
      expect(s.hasNext, isFalse);
      s.next();
      expect(s.index, 2);
      s.goTo(0);
      expect(s.index, 0);
      expect(() => s.goTo(3), throwsRangeError);
      expect(() => s.goTo(-1), throwsRangeError);
    });

    test('jawaban per soal terpisah dan bertahan saat berpindah soal', () {
      final QuestionSession s = QuestionSession(bank());
      addTearDown(s.dispose);
      s.select('c');
      s.check();
      s.next();
      expect(s.progressOf(s.current), AnswerProgress.unanswered);
      s.select('a');
      s.previous();
      expect(s.selectedFor(s.current), 'c');
      expect(s.isChecked(s.current), isTrue);
      s.next();
      expect(s.selectedFor(s.current), 'a');
      expect(s.isChecked(s.current), isFalse);
    });

    test('sesi per bank dibagikan selama aplikasi hidup dan dibersihkan saat clear', () {
      final QuestionSessions sessions = QuestionSessions();
      final QuestionBank b = bank();
      final QuestionSession first = sessions.of(b);
      first.select('a');
      expect(identical(sessions.of(b), first), isTrue);
      sessions.clear();
      expect(identical(sessions.of(b), first), isFalse);
      expect(sessions.of(b).selectedFor(sessions.of(b).current), isNull);
    });
  });
}

AssetCatalog _catalog(MemoryAssetBundle bundle) => AssetCatalog(bundle);
