import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/design/app_colors.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/question_bank/data/question_repository.dart';
import 'package:app/features/question_bank/domain/question_models.dart';
import 'package:app/features/question_bank/presentation/option_tile.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/features/question_bank/presentation/question_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';

const ui.Size _tall = ui.Size(412, 1800);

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

AnswerOption _wrongOption(Question q) =>
    q.options.firstWhere((AnswerOption o) => o.id != q.correctOptionId);

void main() {
  setUpAll(loadAppFonts);

  group('daftar bank', () {
    testWidgets('menampilkan keempat bank dari JSON dengan jumlah soal dan topik', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: _tall);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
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
        expect(find.text('Soal 1 / 8'), findsOneWidget);
      },
    );

    testWidgets('manifest rusak: error halaman dengan Coba Lagi', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.put('assets/questions/manifest.json', '{"schemaVersion":1,"banks":"x"}');
      await pumpApp(tester, size: _tall, bundle: bundle);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.text('Bank soal tidak dapat dimuat'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
    });

    testWidgets('manifest kosong: Belum ada bank soal', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.put('assets/questions/manifest.json', questionManifestJson(<Map<String, Object?>>[]));
      await pumpApp(tester, size: _tall, bundle: bundle);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.text('Belum ada bank soal'), findsOneWidget);
    });
  });

  group('layar soal', () {
    testWidgets(
      'Periksa Jawaban nonaktif hingga ada opsi yang dipilih, lalu opsi ditandai Dipilih',
      (WidgetTester tester) async {
        final AppHandle app = await pumpApp(tester, size: _tall);
        final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
        await _openBank(tester, bank.title);
        final Question q = bank.questions.first;

        expect(find.text(q.text), findsOneWidget);
        for (int i = 0; i < 4; i++) {
          expect(find.text(String.fromCharCode(65 + i)), findsWidgets);
          expect(find.text(q.options[i].text), findsOneWidget);
        }
        FilledButton check() =>
            tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Periksa Jawaban'));
        expect(check().onPressed, isNull);
        expect(find.text('Dipilih'), findsNothing);

        await tester.tap(find.text(q.options[2].text));
        await tester.pump();
        expect(find.text('Dipilih'), findsOneWidget);
        expect(check().onPressed, isNotNull);
        expect(find.text('Benar'), findsNothing);
      },
    );

    testWidgets('jawaban benar: umpan balik Benar dengan ikon, penjelasan, opsi terkunci', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;

      await tester.tap(find.text(q.correctOption.text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();

      expect(find.text('Benar'), findsWidgets);
      expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
      expect(find.text('Penjelasan'), findsOneWidget);
      expect(find.text(q.explanation), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Periksa Jawaban'), findsNothing);

      await tester.tap(find.text(_wrongOption(q).text));
      await tester.pump();
      final List<OptionTile> tiles = tester
          .widgetList<OptionTile>(find.byType(OptionTile))
          .toList();
      expect(tiles.where((OptionTile t) => t.onTap != null), isEmpty);
      expect(tiles.where((OptionTile t) => t.visual == OptionVisual.correct).length, 1);
      expect(tiles.where((OptionTile t) => t.visual == OptionVisual.wrong), isEmpty);
    });

    testWidgets('jawaban salah: Kurang tepat, ikon silang, dan kunci jawaban ditampilkan', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;

      await tester.tap(find.text(_wrongOption(q).text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();

      expect(find.text('Kurang tepat'), findsWidgets);
      expect(find.byIcon(Icons.cancel_rounded), findsWidgets);
      expect(find.text('Jawaban benar: ${q.correctOption.text}'), findsOneWidget);
      expect(find.text('Jawaban benar'), findsOneWidget);
      final List<OptionTile> tiles = tester
          .widgetList<OptionTile>(find.byType(OptionTile))
          .toList();
      expect(tiles.where((OptionTile t) => t.visual == OptionVisual.wrong).length, 1);
      expect(tiles.where((OptionTile t) => t.visual == OptionVisual.answerKey).length, 1);
    });

    testWidgets('Coba Lagi menghapus pilihan soal ini dan membuka opsi kembali', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;

      await tester.tap(find.text(q.options[0].text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump();

      expect(find.text('Periksa Jawaban'), findsOneWidget);
      expect(find.text('Penjelasan'), findsNothing);
      final List<OptionTile> tiles = tester
          .widgetList<OptionTile>(find.byType(OptionTile))
          .toList();
      expect(
        tiles.every((OptionTile t) => t.visual == OptionVisual.idle && t.onTap != null),
        isTrue,
      );
    });

    testWidgets('navigasi Sebelumnya, Berikutnya, dan grid nomor soal melompat langsung', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'frekuensi-amplitudo');
      await _openBank(tester, bank.title);
      expect(find.text('Soal 1 / 10'), findsOneWidget);

      FilledButton button(String label) =>
          tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));
      expect(button('Sebelumnya').onPressed, isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Berikutnya'));
      await tester.pump();
      expect(find.text('Soal 2 / 10'), findsOneWidget);
      expect(find.text(bank.questions[1].text), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate(
          (Widget w) => w is Semantics && w.properties.label == 'Soal 10, belum dijawab',
        ),
      );
      await tester.pump();
      expect(find.text('Soal 10 / 10'), findsOneWidget);
      expect(button('Berikutnya').onPressed, isNull);
      expect(find.text(bank.questions[9].text), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sebelumnya'));
      await tester.pump();
      expect(find.text('Soal 9 / 10'), findsOneWidget);
    });

    testWidgets('grid hanya menandai dipilih atau diperiksa, tidak pernah benar atau salah', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;

      await tester.tap(find.text(_wrongOption(q).text));
      await tester.pump();
      expect(find.bySemanticsLabel('Soal 1, sudah dipilih, sedang dibuka'), findsOneWidget);
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();
      expect(find.bySemanticsLabel('Soal 1, sudah diperiksa, sedang dibuka'), findsOneWidget);
      expect(find.bySemanticsLabel('Soal 2, belum dijawab'), findsOneWidget);

      final Iterable<Material> cells = tester
          .widgetList<Material>(
            find.descendant(of: find.byType(Wrap), matching: find.byType(Material)),
          )
          .where((Material m) => m.color != null);
      for (final Material cell in cells) {
        expect(
          <Color?>[AppColors.ice, AppColors.white],
          contains(cell.color),
          reason: 'warna sel grid',
        );
      }
      handle.dispose();
    });

    testWidgets('umpan balik diumumkan pembaca layar lewat liveRegion', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;
      await tester.tap(find.text(q.correctOption.text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Benar').first),
        isSemantics(label: 'Benar', isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('tidak ada skor, persentase nilai, peringkat, riwayat, atau akun', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      final Question q = bank.questions.first;
      await tester.tap(find.text(q.correctOption.text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();
      for (final String forbidden in <String>[
        'Skor',
        'skor',
        'Nilai akhir',
        'Peringkat',
        'Riwayat',
        'Akun',
        'Benar:',
        'Salah:',
      ]) {
        expect(find.textContaining(forbidden), findsNothing, reason: forbidden);
      }
    });

    testWidgets('keadaan sesi bertahan selama aplikasi hidup dan hilang saat aplikasi ditutup', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      await tester.tap(find.text(bank.questions.first.correctOption.text));
      await tester.pump();
      await tester.tap(find.text('Periksa Jawaban'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Berikutnya'));
      await tester.pump();
      expect(find.text('Soal 2 / 8'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
      await tester.tap(find.text(bank.title));
      await settleFrames(tester, frames: 8);
      expect(find.text('Soal 2 / 8'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sebelumnya'));
      await tester.pump();
      expect(find.text('Penjelasan'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      final AppHandle fresh = await pumpApp(tester, size: _tall);
      expect(fresh.services.sessions, isNot(same(app.services.sessions)));
      await _openBank(tester, bank.title);
      expect(find.text('Soal 1 / 8'), findsOneWidget);
      expect(find.text('Penjelasan'), findsNothing);
    });

    testWidgets(
      'gambar soal yang gagal dimuat menampilkan placeholder dan soal tetap dapat dijawab',
      (WidgetTester tester) async {
        final MemoryAssetBundle bundle = projectBundle();
        bundle.put('assets/questions/img/x.png', Uint8List.fromList(utf8.encode('bukan gambar')));
        final Map<String, Object?> manifest =
            jsonDecode(projectAssets()['assets/questions/manifest.json']! as String)
                as Map<String, Object?>;
        (manifest['banks'] as List<Object?>).add(<String, Object?>{
          'id': 'bergambar',
          'file': 'bergambar.json',
          'questionCount': 1,
        });
        bundle.put('assets/questions/manifest.json', jsonEncode(manifest));
        bundle.put(
          'assets/questions/bergambar.json',
          questionBankJson(
            id: 'bergambar',
            title: 'Bank Bergambar',
            questions: <Map<String, Object?>>[
              sampleQuestion('g1', image: 'assets/questions/img/x.png'),
            ],
          ),
        );
        await pumpApp(tester, size: _tall, bundle: bundle);
        await _openBank(tester, 'Bank Bergambar');
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await tester.pump();
        await tester.pump();
        expect(
          find.text('Gambar soal tidak dapat dimuat. Soal tetap dapat dijawab.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Opsi B'));
        await tester.pump();
        await tester.tap(find.text('Periksa Jawaban'));
        await tester.pump();
        expect(find.text('Benar'), findsWidgets);
      },
    );

    testWidgets('layar soal tanpa overflow pada ponsel kecil dengan teks 200%', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester, size: const ui.Size(320, 568), textScale: 2.0);
      final QuestionBank bank = await _bank(app, 'interferensi-bunyi');
      await _openBank(tester, bank.title);
      expect(tester.takeException(), isNull);
      final Finder option = find.text(bank.questions.first.correctOption.text);
      await tester.scrollUntilVisible(
        option,
        150,
        scrollable: find
            .descendant(of: find.byType(QuestionScreen), matching: find.byType(Scrollable))
            .first,
      );
      await tester.pump();
      await tester.tap(option);
      await tester.pump();
      expect(find.text('Dipilih'), findsOneWidget);
      final Finder check = find.widgetWithText(FilledButton, 'Periksa Jawaban');
      await tester.scrollUntilVisible(
        check,
        150,
        scrollable: find
            .descendant(of: find.byType(QuestionScreen), matching: find.byType(Scrollable))
            .first,
      );
      await tester.tap(check);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Benar'), findsNWidgets(2));
    });

    testWidgets('tidak ada OrganicBackground pada layar soal aktif', (WidgetTester tester) async {
      final AppHandle app = await pumpApp(tester, size: _tall);
      final QuestionBank bank = await _bank(app, 'gelombang-bunyi');
      await _openBank(tester, bank.title);
      expect(find.text('Soal 1 / 8'), findsOneWidget);
      expect(
        find.byWidgetPredicate((Widget w) => w.runtimeType.toString() == 'OrganicBackground'),
        findsNothing,
      );
    });
  });
}
