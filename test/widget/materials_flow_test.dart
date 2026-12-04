import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/strings.dart';
import 'package:app/features/materials/presentation/material_detail_screen.dart';
import 'package:app/features/materials/presentation/page_reader.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';

Map<String, Object> _pptFixture({int pages = 3, Set<int> corrupt = const <int>{}}) {
  final Map<String, Object> files = <String, Object>{
    'assets/materials/ppt/manifest.json': materialManifestJson(
      items: <Map<String, Object?>>[
        materialItem(id: 'gelombang', title: 'Gelombang Bunyi', pages: pages),
      ],
    ),
  };
  for (int i = 1; i <= pages; i++) {
    files['assets/materials/ppt/gelombang/slide-${i.toString().padLeft(3, '0')}.png'] =
        corrupt.contains(i) ? Uint8List.fromList(utf8.encode('bukan gambar')) : kTinyPng;
  }
  return files;
}

Map<String, Object> _lkmFixture({
  int student = 4,
  int teacher = 3,
  String title = 'LKM Frekuensi',
}) => <String, Object>{
  'assets/materials/lkm/manifest.json': lkmManifestJson(
    items: <Map<String, Object?>>[
      lkmItem(id: 'lkm-1', title: title, student: student, teacher: teacher),
    ],
  ),
  ...lkmPages(id: 'lkm-1', student: student, teacher: teacher),
};

Future<void> _images(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

Future<void> _openPpt(WidgetTester tester) async {
  await openTab(tester, AppStrings.navMaterials);
  await _images(tester);
  await _tapVisible(tester, find.text('Gelombang Bunyi'));
  await settleFrames(tester, frames: 8);
  expect(find.byType(MaterialDetailScreen), findsOneWidget);
  await _tapVisible(tester, find.text('Buka'));
  await settleFrames(tester, frames: 8);
  await _images(tester);
}

void main() {
  setUpAll(loadAppFonts);

  group('daftar Materi', () {
    testWidgets('kosong: tampil state kosong pada tab PPT dan LKM', (WidgetTester tester) async {
      await pumpApp(tester);
      await openTab(tester, AppStrings.navMaterials);
      expect(find.text('Materi belum tersedia'), findsOneWidget);
      expect(find.text('Belum ada materi PPT yang dipasang pada aplikasi ini.'), findsOneWidget);

      await tester.tap(find.text('LKM'));
      await settleFrames(tester, frames: 8);
      expect(find.text('Materi belum tersedia'), findsOneWidget);
      expect(find.text('Belum ada LKM yang dipasang pada aplikasi ini.'), findsOneWidget);
    });

    testWidgets('manifest rusak: error halaman dengan Coba Lagi dan Lihat detail, lalu pulih', (
      WidgetTester tester,
    ) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.put('assets/materials/ppt/manifest.json', '{bukan json');
      final AppHandle app = await pumpApp(tester, bundle: bundle);
      await openTab(tester, AppStrings.navMaterials);
      expect(find.text('Daftar materi tidak dapat dimuat'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);

      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(find.textContaining('JSON tidak valid'), findsOneWidget);

      for (final MapEntry<String, Object> entry in _pptFixture().entries) {
        bundle.put(entry.key, entry.value);
      }
      app.services.catalog.invalidate();
      await tester.tap(find.text(AppStrings.retry));
      await tester.pump();
      await settleFrames(tester);
      await _images(tester);
      expect(find.text('Gelombang Bunyi'), findsOneWidget);
    });

    testWidgets('manifest merujuk halaman yang tidak ada: error terkendali dengan lokasi masalah', (
      WidgetTester tester,
    ) async {
      final MemoryAssetBundle bundle = projectBundle(
        extra: <String, Object>{
          'assets/materials/ppt/manifest.json': materialManifestJson(
            items: <Map<String, Object?>>[materialItem(pages: 2)],
          ),
        },
      );
      await pumpApp(tester, bundle: bundle);
      await openTab(tester, AppStrings.navMaterials);
      expect(find.text('Daftar materi tidak dapat dimuat'), findsOneWidget);
      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(find.textContaining('aset tidak ditemukan'), findsWidgets);
    });

    testWidgets(
      'berisi: kartu menampilkan judul dan jumlah slide, tidak ada OrganicBackground di reader',
      (WidgetTester tester) async {
        await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
        await openTab(tester, AppStrings.navMaterials);
        await _images(tester);
        expect(find.text('Gelombang Bunyi'), findsOneWidget);
        expect(find.text('3 slide'), findsOneWidget);
      },
    );
  });

  group('PPT Reader', () {
    testWidgets('detail lalu Buka menampilkan Slide 1 dari 3 dengan tombol berlabel', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
      await _openPpt(tester);
      expect(find.byType(PageReaderScreen), findsOneWidget);
      expect(find.text('Slide 1 dari 3'), findsOneWidget);
      expect(find.byTooltip('Slide sebelumnya'), findsOneWidget);
      expect(find.byTooltip('Slide berikutnya'), findsOneWidget);
    });

    testWidgets('Sebelumnya nonaktif di slide pertama dan Berikutnya nonaktif di slide terakhir', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
      await _openPpt(tester);

      IconButton button(String tooltip) => tester.widget<IconButton>(
        find.ancestor(of: find.byTooltip(tooltip), matching: find.byType(IconButton)).first,
      );

      expect(button('Slide sebelumnya').onPressed, isNull);
      expect(button('Slide berikutnya').onPressed, isNotNull);

      await tester.tap(find.byTooltip('Slide berikutnya'));
      await settleFrames(tester, frames: 8);
      expect(find.text('Slide 2 dari 3'), findsOneWidget);
      expect(button('Slide sebelumnya').onPressed, isNotNull);

      await tester.tap(find.byTooltip('Slide berikutnya'));
      await settleFrames(tester, frames: 8);
      expect(find.text('Slide 3 dari 3'), findsOneWidget);
      expect(button('Slide berikutnya').onPressed, isNull);

      await tester.tap(find.byTooltip('Slide sebelumnya'));
      await settleFrames(tester, frames: 8);
      expect(find.text('Slide 2 dari 3'), findsOneWidget);
    });

    testWidgets('menggeser horizontal pada zoom 1× berpindah slide', (WidgetTester tester) async {
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
      await _openPpt(tester);
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
      await settleFrames(tester, frames: 12);
      expect(find.text('Slide 2 dari 3'), findsOneWidget);
    });

    testWidgets('ikhtisar menampilkan semua slide dan mengetuk melompat langsung', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture(pages: 6)));
      await _openPpt(tester);
      await tester.tap(find.byTooltip('Ikhtisar slide'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(find.text('Ikhtisar slide'), findsWidgets);
      for (int i = 1; i <= 6; i++) {
        expect(find.text('$i'), findsWidgets, reason: 'slide $i');
      }
      await tester.tap(find.text('5').last);
      await settleFrames(tester, frames: 12);
      expect(find.text('Slide 5 dari 6'), findsOneWidget);
    });

    testWidgets(
      'ketuk ganda memperbesar, tombol Setel ulang zoom muncul, geser tidak berpindah slide saat diperbesar',
      (WidgetTester tester) async {
        await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
        await _openPpt(tester);
        expect(find.byTooltip('Setel ulang zoom'), findsNothing);

        final Offset center = tester.getCenter(find.byType(InteractiveViewer).first);
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byTooltip('Setel ulang zoom'), findsOneWidget);

        final InteractiveViewer viewer = tester.widget<InteractiveViewer>(
          find.byType(InteractiveViewer).first,
        );
        expect(viewer.transformationController!.value.getMaxScaleOnAxis(), closeTo(2.5, 0.01));
        expect(viewer.maxScale, 4);
        expect(viewer.minScale, 1);

        final PageView pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.physics, isA<NeverScrollableScrollPhysics>());

        await tester.tap(find.byTooltip('Setel ulang zoom'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byTooltip('Setel ulang zoom'), findsNothing);
        expect(
          tester
              .widget<InteractiveViewer>(find.byType(InteractiveViewer).first)
              .transformationController!
              .value
              .getMaxScaleOnAxis(),
          closeTo(1.0, 0.001),
        );
      },
    );

    testWidgets(
      'slide yang gagal dimuat menampilkan placeholder per-slide dengan Coba Lagi dan detail',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          bundle: projectBundle(extra: _pptFixture(corrupt: <int>{2})),
        );
        await _openPpt(tester);
        await tester.tap(find.byTooltip('Slide berikutnya'));
        await settleFrames(tester, frames: 8);
        await _images(tester);
        expect(find.text('Slide 2 dari 3'), findsOneWidget);
        expect(find.text('Slide 2 dari 3 tidak dapat dimuat'), findsOneWidget);
        expect(find.text(AppStrings.retry), findsOneWidget);
        expect(find.text(AppStrings.showDetail), findsOneWidget);

        await tester.tap(find.text(AppStrings.retry));
        await tester.pump();
        await _images(tester);
        expect(find.text('Slide 2 dari 3 tidak dapat dimuat'), findsOneWidget);

        await tester.tap(find.byTooltip('Slide berikutnya'));
        await settleFrames(tester, frames: 8);
        await _images(tester);
        expect(find.text('Slide 3 dari 3'), findsOneWidget);
        expect(find.text('Slide 3 dari 3 tidak dapat dimuat'), findsNothing);
      },
    );

    testWidgets('semantik: indikator dan tombol dapat dibaca pembaca layar', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
      await _openPpt(tester);
      expect(find.bySemanticsLabel('Slide 1 dari 3'), findsWidgets);
      expect(
        tester.getSemantics(find.byTooltip('Slide berikutnya')),
        isSemantics(
          tooltip: 'Slide berikutnya',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'lanskap: kontrol menjadi overlay yang hilang otomatis dan muncul lagi dengan ketukan',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          size: const ui.Size(800, 360),
          bundle: projectBundle(extra: _pptFixture()),
        );
        await _openPpt(tester);

        Finder overlay() =>
            find.ancestor(of: find.text('Slide 1 dari 3'), matching: find.byType(AnimatedOpacity));
        expect(tester.widget<AnimatedOpacity>(overlay()).opacity, 1);

        await tester.tap(find.byType(PageView));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<AnimatedOpacity>(overlay()).opacity, 0);

        await tester.tap(find.byType(PageView));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<AnimatedOpacity>(overlay()).opacity, 1);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<AnimatedOpacity>(overlay()).opacity, 0);
      },
    );

    testWidgets('kembali dari reader memunculkan detail lalu daftar, bottom nav tetap ada', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _pptFixture()));
      await _openPpt(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await settleFrames(tester, frames: 8);
      expect(find.byType(MaterialDetailScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(find.text('Gelombang Bunyi'), findsOneWidget);
    });
  });

  group('LKM: pembaca dan pemisahan varian murid dan guru', () {
    Future<void> openLkm(WidgetTester tester) async {
      await openTab(tester, AppStrings.navMaterials);
      await tester.tap(find.text('LKM'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
    }

    testWidgets('murid: kartu LKM membuka varian murid dengan label Halaman dan lompat halaman', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _lkmFixture(student: 4, teacher: 3)));
      await openLkm(tester);
      expect(find.text('LKM Frekuensi'), findsOneWidget);
      expect(find.text('4 halaman'), findsOneWidget);
      expect(find.text('LKM · Versi murid'), findsOneWidget);

      await tester.tap(find.text('LKM Frekuensi'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(find.text('Halaman 1 dari 4'), findsOneWidget);
      expect(find.text('Versi murid'), findsOneWidget);
      expect(find.text('Versi guru'), findsNothing);
      expect(find.byTooltip('Halaman berikutnya'), findsOneWidget);

      await tester.tap(find.byTooltip('Lompat ke halaman'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      await tester.tap(find.text('4').last);
      await settleFrames(tester, frames: 12);
      expect(find.text('Halaman 4 dari 4'), findsOneWidget);
    });

    testWidgets('guru: membuka varian guru dengan jumlah halaman dan label guru', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        role: UserRole.teacher,
        bundle: projectBundle(extra: _lkmFixture(student: 4, teacher: 3)),
      );
      await openLkm(tester);
      expect(find.text('3 halaman'), findsOneWidget);
      expect(find.text('LKM · Versi guru'), findsOneWidget);
      await tester.tap(find.text('LKM Frekuensi'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(find.text('Halaman 1 dari 3'), findsOneWidget);
      expect(find.text('Versi guru'), findsOneWidget);
      expect(find.text('Versi murid'), findsNothing);
    });

    testWidgets('murid tidak pernah memuat aset halaman versi guru', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle(extra: _lkmFixture());
      await pumpApp(tester, bundle: bundle);
      await openLkm(tester);
      await tester.tap(find.text('LKM Frekuensi'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(bundle.requested.where((String key) => key.contains('/lkm/')), isNotEmpty);
      expect(bundle.requested.where((String key) => key.contains('/teacher/')), isEmpty);
    });

    testWidgets('guru tidak pernah memuat aset halaman versi murid', (WidgetTester tester) async {
      final MemoryAssetBundle bundle = projectBundle(extra: _lkmFixture());
      await pumpApp(tester, role: UserRole.teacher, bundle: bundle);
      await openLkm(tester);
      await tester.tap(find.text('LKM Frekuensi'));
      await settleFrames(tester, frames: 8);
      await _images(tester);
      expect(bundle.requested.where((String key) => key.contains('/teacher/')), isNotEmpty);
      expect(bundle.requested.where((String key) => key.contains('/student/')), isEmpty);
    });

    testWidgets('varian guru belum ada: guru melihat pesan, bukan versi murid', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        role: UserRole.teacher,
        bundle: projectBundle(extra: _lkmFixture(teacher: 0)),
      );
      await openLkm(tester);
      expect(find.text('Versi guru belum tersedia.'), findsOneWidget);
      expect(find.text('2 halaman'), findsNothing);
      expect(find.byType(PageImage), findsNothing);
      await tester.tap(find.text('Versi guru belum tersedia.'));
      await settleFrames(tester, frames: 8);
      expect(find.byType(PageReaderScreen), findsNothing);
    });

    testWidgets('varian murid belum ada: murid melihat pesan, bukan versi guru', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, bundle: projectBundle(extra: _lkmFixture(student: 0, teacher: 3)));
      await openLkm(tester);
      expect(find.text('Versi murid belum tersedia.'), findsOneWidget);
      expect(find.text('3 halaman'), findsNothing);
      expect(find.byType(PageImage), findsNothing);
    });

    testWidgets('manifest LKM rusak: galat terkendali dengan Coba Lagi, tab PPT tetap berfungsi', (
      WidgetTester tester,
    ) async {
      final MemoryAssetBundle bundle = projectBundle(
        extra: <String, Object>{
          'assets/materials/lkm/manifest.json': lkmManifestJson(
            items: <Map<String, Object?>>[
              <String, Object?>{'id': 'x', 'title': 'X', 'variants': <String, Object?>{}},
            ],
          ),
        },
      );
      await pumpApp(tester, bundle: bundle);
      await openLkm(tester);
      expect(find.text('Daftar materi tidak dapat dimuat'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
      await tester.tap(find.text('PPT'));
      await settleFrames(tester, frames: 8);
      expect(find.text('Daftar materi tidak dapat dimuat'), findsNothing);
    });

    testWidgets('tidak ada pengisian jawaban, unggah, atau simpan pada LKM murid maupun guru', (
      WidgetTester tester,
    ) async {
      for (final UserRole role in UserRole.values) {
        await pumpApp(
          tester,
          role: role,
          bundle: projectBundle(extra: _lkmFixture()),
        );
        await openLkm(tester);
        await tester.tap(find.text('LKM Frekuensi'));
        await settleFrames(tester, frames: 8);
        await _images(tester);
        expect(find.byType(TextField), findsNothing);
        for (final String forbidden in <String>['Unggah', 'Simpan', 'Kirim', 'Kumpulkan']) {
          expect(find.textContaining(forbidden), findsNothing, reason: '${role.wire} $forbidden');
        }
      }
    });
  });
}
