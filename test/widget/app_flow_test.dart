import 'dart:async';
import 'dart:ui' as ui;

import 'package:app/core/strings.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/materials/presentation/materials_screen.dart';
import 'package:app/features/onboarding/splash_screen.dart';
import 'package:app/features/onboarding/welcome_screen.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/features/virtual_lab/domain/experiment_mode.dart';
import 'package:app/features/virtual_lab/engine/audio_engine.dart';
import 'package:app/features/virtual_lab/engine/experiment_controller.dart';
import 'package:app/features/virtual_lab/widgets/lab_screen.dart';
import 'package:app/shared/widgets/brand_logos.dart';
import 'package:app/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';

class _HangingBundle extends MemoryAssetBundle {
  _HangingBundle() : super(<String, Object>{});

  final Completer<ByteData> never = Completer<ByteData>();
  bool hang = true;

  @override
  Future<ByteData> load(String key) {
    if (hang && key == 'AssetManifest.bin') return never.future;
    return super.load(key);
  }
}

Finder _logo(String label) => find.byWidgetPredicate(
  (Widget w) => w is Semantics && w.properties.label == label && w.properties.image == true,
);

Future<void> finishSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> settleReveal(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1300));
}

void main() {
  setUpAll(loadAppFonts);

  group('splash', () {
    testWidgets(
      'menampilkan kedua logo asli, tagline, dan indikator tipis lalu masuk ke layar sambutan',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await pumpApp(tester, skipSplash: false);
        expect(find.bySemanticsLabel('Logo VISWA'), findsOneWidget);
        expect(find.bySemanticsLabel('Logo Universitas Negeri Surabaya'), findsOneWidget);
        expect(find.text(AppStrings.tagline), findsOneWidget);
        expect(find.text(AppStrings.universityName), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.byType(WelcomeScreen), findsNothing);

        await finishSplash(tester);
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets(
      'perkenalan merek sekitar 2,2 detik, tidak berkedip, lalu sambutan menunggu pilihan peran',
      (WidgetTester tester) async {
        await pumpApp(tester, skipSplash: false);
        await tester.pump(const Duration(milliseconds: 1500));
        expect(find.byType(WelcomeScreen), findsNothing);
        expect(find.text(AppStrings.tagline), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(WelcomeScreen), findsOneWidget);
        await tester.pump(const Duration(seconds: 30));
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);
      },
    );

    testWidgets('inisialisasi cepat tidak menahan lebih lama dari durasi perkenalan', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, home: const SplashGate(introDuration: Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('logo UNESA di kiri logo VISWA, sama tinggi, proporsi asli terjaga', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, skipSplash: false);
      await settleReveal(tester);
      final List<Image> images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images.length, 2);
      for (final Image image in images) {
        expect(image.fit, BoxFit.contain);
        expect(image.width, isNull);
        expect(image.height, 96);
      }
      await tester.runAsync(() async {
        for (final Element element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pump();
      final Rect unesa = tester.getRect(_logo('Logo Universitas Negeri Surabaya'));
      final Rect viswa = tester.getRect(_logo('Logo VISWA'));
      expect(unesa.right, lessThan(viswa.left));
      expect(unesa.height, closeTo(viswa.height, 0.5));
      expect((unesa.center.dy - viswa.center.dy).abs(), lessThan(0.5));
      expect(unesa.width / unesa.height, closeTo(1.0, 0.02));
      expect(viswa.width / viswa.height, closeTo(1491 / 1055, 0.02));
      await finishSplash(tester);
    });

    testWidgets('susunan splash tidak bergeser saat gambar logo selesai didekode', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, skipSplash: false);
      await settleReveal(tester);
      Rect lockup() => tester.getRect(find.byType(BrandLockup));
      Rect unesa() => tester.getRect(_logo('Logo Universitas Negeri Surabaya'));
      Rect viswa() => tester.getRect(_logo('Logo VISWA'));
      final Rect beforeLockup = lockup();
      final Rect beforeUnesa = unesa();
      final Rect beforeViswa = viswa();
      expect(beforeViswa.width, closeTo(96 * viswaLogoAspectRatio, 0.5));
      expect(beforeUnesa.width, closeTo(96, 0.5));

      await tester.runAsync(() async {
        for (final Element element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(lockup().left, closeTo(beforeLockup.left, 0.5));
      expect(lockup().width, closeTo(beforeLockup.width, 0.5));
      expect(unesa().left, closeTo(beforeUnesa.left, 0.5));
      expect(viswa().left, closeTo(beforeViswa.left, 0.5));
      expect(viswa().width, closeTo(beforeViswa.width, 0.5));

      final Finder fades = find.descendant(
        of: find.byType(BrandLockup),
        matching: find.byType(AnimatedOpacity),
      );
      expect(fades, findsNWidgets(2));
      for (final AnimatedOpacity fade in tester.widgetList<AnimatedOpacity>(fades)) {
        expect(fade.opacity, 1.0);
      }
      for (final RenderAnimatedOpacity render in tester.renderObjectList<RenderAnimatedOpacity>(
        fades,
      )) {
        expect(render.opacity.value, 1.0);
      }
      await finishSplash(tester);
    });

    for (final (ui.Size size, double scale) in <(ui.Size, double)>[
      (const ui.Size(320, 568), 1.0),
      (const ui.Size(320, 568), 2.0),
      (const ui.Size(412, 915), 1.0),
      (const ui.Size(800, 360), 1.0),
      (const ui.Size(1280, 800), 1.0),
    ]) {
      testWidgets(
        'pasangan logo splash muat tanpa overflow (${size.width.toInt()}×${size.height.toInt()} teks ${(scale * 100).round()}%)',
        (WidgetTester tester) async {
          await pumpApp(tester, skipSplash: false, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          final Rect unesa = tester.getRect(_logo('Logo Universitas Negeri Surabaya'));
          final Rect viswa = tester.getRect(_logo('Logo VISWA'));
          final Rect screen = Offset.zero & size;
          expect(screen.contains(unesa.topLeft) && screen.contains(unesa.bottomRight), isTrue);
          expect(screen.contains(viswa.topLeft) && screen.contains(viswa.bottomRight), isTrue);
          expect(unesa.right, lessThan(viswa.left));
          await finishSplash(tester);
        },
      );
    }

    testWidgets('timeout menampilkan error yang bisa ditindaklanjuti, lalu Coba Lagi berhasil', (
      WidgetTester tester,
    ) async {
      final _HangingBundle bundle = _HangingBundle();
      await pumpApp(
        tester,
        bundle: bundle,
        home: const SplashGate(
          introDuration: Duration(milliseconds: 600),
          timeout: Duration(seconds: 1),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Aplikasi belum siap'), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
      expect(find.text(AppStrings.showDetail), findsOneWidget);

      await tester.tap(find.text(AppStrings.showDetail));
      await tester.pump();
      expect(find.textContaining('Persiapan melebihi 1 detik'), findsOneWidget);

      bundle.hang = false;
      for (final MapEntry<String, Object> e in projectAssets().entries) {
        bundle.put(e.key, e.value);
      }
      await tester.tap(find.text(AppStrings.retry));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets(
      'bundle tanpa konten: kegagalan satu fitur tidak menjatuhkan aplikasi, Beranda murid tetap tampil',
      (WidgetTester tester) async {
        final MemoryAssetBundle empty = MemoryAssetBundle(<String, Object>{});
        await pumpApp(
          tester,
          bundle: empty,
          home: const SplashGate(introDuration: Duration(milliseconds: 300)),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(WelcomeScreen), findsOneWidget);
        await tester.tap(find.text(AppStrings.studentCardAction));
        await tester.pump();
        await settleFrames(tester);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('PPT & LKM'), findsOneWidget);
        expect(find.text('Latihan soal berwaktu'), findsOneWidget);
      },
    );

    testWidgets('aset logo hilang: teks cadangan tampil dan aplikasi tetap lanjut', (
      WidgetTester tester,
    ) async {
      final MemoryAssetBundle bundle = projectBundle();
      bundle.removeWhere((String path) => path.startsWith('assets/brand/'));
      await pumpApp(
        tester,
        bundle: bundle,
        home: const SplashGate(introDuration: Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('UNESA'), findsOneWidget);
      expect(find.text(AppStrings.appName), findsWidgets);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });
  });

  group('Beranda', () {
    testWidgets(
      'menampilkan hero, pintasan eksperimen, kartu tujuan dengan hitungan nyata, dan logo UNESA',
      (WidgetTester tester) async {
        await pumpApp(tester);
        expect(find.text('Halo! Siap eksplorasi bunyi?'), findsOneWidget);
        expect(find.text('Mulai Eksperimen'), findsOneWidget);
        expect(find.text('Buka Virtual Lab'), findsOneWidget);
        for (final ExperimentMode mode in ExperimentMode.values) {
          expect(find.widgetWithText(InkWell, mode.label), findsOneWidget, reason: mode.label);
        }
        expect(find.text('4 bank soal'), findsOneWidget);
        expect(find.text('0 PPT · 0 LKM'), findsOneWidget);
        expect(find.text(AppStrings.universityName), findsNothing);
      },
    );

    for (final (ui.Size size, double scale) in <(ui.Size, double)>[
      (const ui.Size(320, 568), 1.0),
      (const ui.Size(320, 568), 2.0),
      (const ui.Size(412, 915), 1.0),
      (const ui.Size(800, 360), 1.0),
      (const ui.Size(1280, 800), 1.5),
    ]) {
      testWidgets(
        'header: logo UNESA di kiri logo VISWA lalu judul VISWA (${size.width.toInt()}×${size.height.toInt()} teks ${(scale * 100).round()}%)',
        (WidgetTester tester) async {
          await pumpApp(tester, size: size, textScale: scale);
          await settleFrames(tester);
          expect(tester.takeException(), isNull);
          final Rect unesa = tester.getRect(_logo('Logo Universitas Negeri Surabaya'));
          final Rect viswa = tester.getRect(_logo('Logo VISWA'));
          final Rect title = tester.getRect(
            find.descendant(of: find.byType(HomeScreen), matching: find.text(AppStrings.appName)),
          );
          expect(unesa.right, lessThan(viswa.left));
          expect(viswa.right, lessThanOrEqualTo(title.left + 0.5));
          expect(unesa.height, closeTo(32, 0.5));
          expect(viswa.height, closeTo(32, 0.5));
          expect(unesa.height, greaterThanOrEqualTo(28));
          expect(unesa.left, greaterThanOrEqualTo(0));
          expect(title.right, lessThanOrEqualTo(size.width + 0.5));
        },
      );
    }

    testWidgets('logo UNESA hanya satu kali di Beranda (header), footer berupa teks', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await settleFrames(tester);
      expect(_logo('Logo Universitas Negeri Surabaya'), findsOneWidget);
      expect(_logo('Logo VISWA'), findsOneWidget);
      expect(find.byType(Image), findsNWidgets(2));
    });

    testWidgets('tidak ada kartu progres, skor, atau profil', (WidgetTester tester) async {
      await pumpApp(tester);
      for (final String forbidden in <String>[
        'Skor',
        'skor',
        'Progres',
        'progres',
        'Profil',
        'Akun',
        'Peringkat',
      ]) {
        expect(find.textContaining(forbidden), findsNothing, reason: forbidden);
      }
    });

    testWidgets('skeleton Beranda memiliki struktur hero, tiga chip, dan dua kartu', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const ui.Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeSkeleton())));
      await tester.pump();
      expect(find.byType(SkeletonBox), findsAtLeastNWidgets(7));
      expect(find.byType(SkeletonChipRow), findsOneWidget);
    });
  });

  group('navigasi empat destinasi', () {
    testWidgets('bottom nav di ponsel memuat empat label dan ikon terisi untuk tab aktif', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      for (final String label in <String>[
        AppStrings.navHome,
        AppStrings.navLab,
        AppStrings.navMaterials,
        AppStrings.navQuestions,
      ]) {
        expect(
          find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
          findsOneWidget,
        );
      }
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.science_outlined), findsOneWidget);

      await openTab(tester, AppStrings.navLab);
      expect(find.byIcon(Icons.science_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byType(LabScreen), findsOneWidget);
    });

    testWidgets('berpindah ke Materi dan Bank Soal dan kembali ke Beranda', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, AppStrings.navMaterials);
      expect(find.byType(MaterialsScreen), findsOneWidget);
      await openTab(tester, AppStrings.navQuestions);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
      await openTab(tester, AppStrings.navHome);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('hero dan pintasan chip membuka Lab, chip langsung ke mode yang dipilih', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Buka Virtual Lab'));
      await settleFrames(tester);
      expect(find.byType(LabScreen), findsOneWidget);
      expect(labOf(tester).mode, ExperimentMode.intro);

      await openTab(tester, AppStrings.navHome);
      await tester.tap(find.widgetWithText(InkWell, 'Two Sources'));
      await settleFrames(tester);
      expect(find.byType(LabScreen), findsOneWidget);
      expect(labOf(tester).mode, ExperimentMode.twoSources);
    });

    testWidgets(
      'kartu Materi dan Bank Soal di Beranda membuka tab yang sesuai (maks. 2 ketukan ke aktivitas inti)',
      (WidgetTester tester) async {
        await pumpApp(tester);
        await tester.tap(find.text('4 bank soal'));
        await settleFrames(tester);
        expect(find.byType(QuestionBankScreen), findsOneWidget);
      },
    );

    testWidgets('state tab bertahan: parameter Lab tetap saat berpindah tab dan kembali', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, AppStrings.navLab);
      labOf(tester).setIntroFrequency(700);
      await openTab(tester, AppStrings.navMaterials);
      await openTab(tester, AppStrings.navLab);
      expect(labOf(tester).intro.frequency, 700);
      expect(find.byType(LabBody), findsOneWidget);
    });

    testWidgets(
      'Lab dijeda saat meninggalkan tab dan dilanjutkan bila sebelumnya berjalan, suara tidak otomatis',
      (WidgetTester tester) async {
        final AppHandle app = await pumpApp(tester);
        await openTab(tester, AppStrings.navLab);
        final ExperimentController lab = labOf(tester);
        await tester.tap(find.text(AppStrings.audioOff));
        await tester.pump();
        await tester.pump();
        lab.play();
        await tester.pump(const Duration(milliseconds: 100));
        expect(lab.isRunning, isTrue);
        expect(lab.audioStatus, AudioStatus.on);

        await openTab(tester, AppStrings.navHome);
        expect(lab.isRunning, isFalse);
        expect(lab.audioStatus, AudioStatus.off);
        expect(app.audio.isPlaying, isFalse);

        await openTab(tester, AppStrings.navLab);
        expect(lab.isRunning, isTrue);
        expect(lab.audioStatus, AudioStatus.off);
        lab.pause();
      },
    );

    testWidgets('aplikasi ke background menjeda Lab dan menghentikan suara', (
      WidgetTester tester,
    ) async {
      final AppHandle app = await pumpApp(tester);
      await openTab(tester, AppStrings.navLab);
      final ExperimentController lab = labOf(tester);
      lab.play();
      await tester.tap(find.text(AppStrings.audioOff));
      await tester.pump();
      await tester.pump();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(lab.isRunning, isFalse);
      expect(app.audio.isPlaying, isFalse);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(lab.isRunning, isFalse);
      expect(lab.audioStatus, AudioStatus.off);
    });

    testWidgets('ketukan pada tab yang aktif kembali ke akar tab tersebut', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, AppStrings.navQuestions);
      await tester.tap(find.byType(InkWell).first);
      await settleFrames(tester, frames: 8);
      expect(find.text('Mulai Latihan'), findsOneWidget);
      await openTab(tester, AppStrings.navQuestions);
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
    });
  });

  group('tombol kembali Android', () {
    Future<List<String>> trackExit(WidgetTester tester) async {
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
      return calls;
    }

    testWidgets('di Beranda keluar dari aplikasi', (WidgetTester tester) async {
      final List<String> calls = await trackExit(tester);
      await pumpApp(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(calls, contains('SystemNavigator.pop'));
    });

    testWidgets('di akar tab lain kembali ke Beranda tanpa keluar', (WidgetTester tester) async {
      final List<String> calls = await trackExit(tester);
      await pumpApp(tester);
      await openTab(tester, AppStrings.navMaterials);
      await tester.binding.handlePopRoute();
      await settleFrames(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(calls, isNot(contains('SystemNavigator.pop')));
    });

    testWidgets('di dalam halaman tab menutup halaman itu lebih dulu', (WidgetTester tester) async {
      final List<String> calls = await trackExit(tester);
      await pumpApp(tester);
      await openTab(tester, AppStrings.navQuestions);
      await tester.tap(find.byType(InkWell).first);
      await settleFrames(tester, frames: 8);
      expect(find.text('Mulai Latihan'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await settleFrames(tester, frames: 8);
      expect(find.byType(QuestionBankScreen), findsOneWidget);
      expect(find.text('Mulai Latihan'), findsNothing);
      expect(calls, isNot(contains('SystemNavigator.pop')));
    });
  });

  group('responsif', () {
    testWidgets('tablet memakai NavigationRail dengan label, lebar besar memakai rail diperluas', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: const ui.Size(700, 900));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended, isFalse);
      for (final String label in <String>[
        AppStrings.navHome,
        AppStrings.navLab,
        AppStrings.navMaterials,
        AppStrings.navQuestions,
      ]) {
        expect(
          find.descendant(of: find.byType(NavigationRail), matching: find.text(label)),
          findsOneWidget,
        );
      }
    });

    testWidgets('lebar >= 840 dp: rail diperluas', (WidgetTester tester) async {
      await pumpApp(tester, size: const ui.Size(1000, 800));
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended, isTrue);
    });

    testWidgets('ponsel lanskap (lebar >= 600) memakai rail sebagai pengganti bottom nav', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: const ui.Size(800, 360));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    for (final (String, ui.Size, double) c in <(String, ui.Size, double)>[
      ('320×568 teks 100%', const ui.Size(320, 568), 1.0),
      ('320×568 teks 200%', const ui.Size(320, 568), 2.0),
      ('412×915 teks 200%', const ui.Size(412, 915), 2.0),
      ('800×360 teks 100%', const ui.Size(800, 360), 1.0),
      ('1280×800 teks 150%', const ui.Size(1280, 800), 1.5),
    ]) {
      testWidgets('semua tab tanpa overflow: ${c.$1}', (WidgetTester tester) async {
        await pumpApp(tester, size: c.$2, textScale: c.$3);
        for (final String label in <String>[
          AppStrings.navHome,
          AppStrings.navLab,
          AppStrings.navMaterials,
          AppStrings.navQuestions,
          AppStrings.navHome,
        ]) {
          await openTab(tester, label);
          expect(tester.takeException(), isNull, reason: '${c.$1} tab $label');
        }
      });
    }
  });

  testWidgets(
    'NavigationBar menandai tab aktif dengan pil ICE BLUE dan label tebal, bukan hanya warna',
    (WidgetTester tester) async {
      await pumpApp(tester);
      final NavigationBarThemeData theme = Theme.of(
        tester.element(find.byType(NavigationBar)),
      ).navigationBarTheme;
      expect(theme.indicatorColor, const Color(0xFFE4F2FD));
      expect(theme.indicatorShape, isA<StadiumBorder>());
      expect(theme.height, 72);
      expect(theme.labelBehavior, NavigationDestinationLabelBehavior.alwaysShow);
    },
  );
}
