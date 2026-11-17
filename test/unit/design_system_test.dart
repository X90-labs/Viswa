import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app/core/design/app_colors.dart';
import 'package:app/core/design/app_shadows.dart';
import 'package:app/core/design/app_spacing.dart';
import 'package:app/core/design/app_text.dart';
import 'package:app/core/design/app_theme.dart';
import 'package:app/core/design/sim_colors.dart';
import 'package:app/features/question_bank/presentation/option_tile.dart';
import 'package:app/shared/widgets/organic_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render_helpers.dart';

double _channel(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

double contrast(Color a, Color b) {
  final double la = luminance(a);
  final double lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

int hex(Color c) => c.toARGB32();

class _OnWhite extends CustomPainter {
  const _OnWhite(this.inner);

  final CustomPainter inner;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.background);
    inner.paint(canvas, size);
  }

  @override
  bool shouldRepaint(_OnWhite oldDelegate) => true;
}

void main() {
  group('palet warna sesuai spesifikasi', () {
    test('palet inti', () {
      expect(hex(AppColors.ice), 0xFFE4F2FD);
      expect(hex(AppColors.light), 0xFF90CAF8);
      expect(hex(AppColors.primary), 0xFF2196F3);
      expect(hex(AppColors.deep), 0xFF0E47A1);
      expect(hex(AppColors.background), 0xFFFFFFFF);
      expect(hex(AppColors.textPrimary), 0xFF17324D);
      expect(hex(AppColors.textSecondary), 0xFF52677D);
      expect(hex(AppColors.border), 0xFFD5E8FA);
    });

    test('warna semantik, tint, dan turunan', () {
      expect(hex(AppColors.success), 0xFF218653);
      expect(hex(AppColors.warning), 0xFFB7791F);
      expect(hex(AppColors.error), 0xFFC62828);
      expect(hex(AppColors.successTint), 0xFFE6F4EC);
      expect(hex(AppColors.warningTint), 0xFFFBF1DE);
      expect(hex(AppColors.errorTint), 0xFFFCE8E8);
      expect(hex(AppColors.warningText), 0xFF8A5A12);
      expect(hex(AppColors.borderStrong), 0xFF7C93AA);
      expect(hex(AppColors.blue100), 0xFFC3E1FB);
      expect(hex(AppColors.blue300), 0xFF64B5F6);
      expect(hex(AppColors.blue700), 0xFF1565C0);
      expect(hex(AppColors.blue800), 0xFF0B3A85);
      expect(hex(AppColors.disabledFill), 0xFFEEF3F8);
      expect(hex(AppColors.disabledText), 0xFF8FA0B2);
      expect(hex(AppColors.scrim), 0x6617324D);
      expect(AppColors.scrim.a, closeTo(0.4, 0.002));
    });

    test('palet ilmiah kanvas', () {
      expect(hex(SimColors.canvas), 0xFFFAFCFE);
      expect(hex(SimColors.grid), 0xFFE3ECF5);
      expect(hex(SimColors.axis), 0xFF52677D);
      expect(hex(SimColors.waveA), 0xFF2196F3);
      expect(hex(SimColors.waveB), 0xFF0E47A1);
      expect(hex(SimColors.waveSum), 0xFF17324D);
      expect(hex(SimColors.compression), 0xFF0E47A1);
      expect(hex(SimColors.compressionSoft), 0xFF2196F3);
      expect(hex(SimColors.rarefaction), 0xFFC77D2E);
      expect(hex(SimColors.rarefactionSoft), 0xFFF6E7C8);
      expect(hex(SimColors.equilibrium), 0xFFFFFFFF);
      expect(hex(SimColors.constructive), 0xFF2196F3);
      expect(hex(SimColors.destructive), 0xFFC77D2E);
      expect(hex(SimColors.incident), 0xFF2196F3);
      expect(hex(SimColors.reflected), 0xFF0E47A1);
      expect(hex(SimColors.boundary), 0xFF17324D);
      expect(hex(SimColors.marker), 0xFFC62828);
    });
  });

  group('kontras WCAG 2.1', () {
    final List<(String, Color, Color, double)> table = <(String, Color, Color, double)>[
      ('Text Primary di Background', AppColors.textPrimary, AppColors.background, 13.1),
      ('Text Secondary di Background', AppColors.textSecondary, AppColors.background, 5.8),
      ('Text Secondary di Ice', AppColors.textSecondary, AppColors.ice, 5.1),
      ('Text Primary di Ice', AppColors.textPrimary, AppColors.ice, 11.5),
      ('Putih di Deep', AppColors.white, AppColors.deep, 8.6),
      ('Deep di Ice', AppColors.deep, AppColors.ice, 7.6),
      ('Putih di Primary', AppColors.white, AppColors.primary, 3.1),
      ('Primary di Background', AppColors.primary, AppColors.background, 3.1),
      ('Putih di Success', AppColors.white, AppColors.success, 4.6),
      ('Putih di Error', AppColors.white, AppColors.error, 5.6),
      ('Putih di Warning', AppColors.white, AppColors.warning, 3.6),
      ('Border di Background', AppColors.border, AppColors.background, 1.25),
      ('Border strong di Background', AppColors.borderStrong, AppColors.background, 3.2),
    ];

    for (final (String name, Color fg, Color bg, double expected) in table) {
      test('$name ≈ $expected:1 seperti tabel 3.5', () {
        expect(contrast(fg, bg), closeTo(expected, 0.06));
      });
    }

    test('pasangan teks yang dipakai UI memenuhi AA (≥ 4,5:1)', () {
      final List<(String, Color, Color)> textPairs = <(String, Color, Color)>[
        ('teks utama', AppColors.textPrimary, AppColors.background),
        ('teks pendukung', AppColors.textSecondary, AppColors.background),
        ('teks pendukung di ice', AppColors.textSecondary, AppColors.ice),
        ('tombol utama', AppColors.white, AppColors.deep),
        ('tombol utama ditekan', AppColors.white, AppColors.blue800),
        ('tombol tonal', AppColors.deep, AppColors.ice),
        ('tombol tonal ditekan', AppColors.deep, AppColors.blue100),
        ('teks peringatan', AppColors.warningText, AppColors.warningTint),
        ('teks di opsi benar', AppColors.textPrimary, AppColors.successTint),
        ('teks di opsi salah', AppColors.textPrimary, AppColors.errorTint),
        ('label error di tint error', AppColors.error, AppColors.errorTint),
        ('label status suara aktif', AppColors.success, AppColors.background),
        ('label kanvas', SimColors.axis, SimColors.canvas),
        ('snackbar', AppColors.white, AppColors.textPrimary),
      ];
      for (final (String name, Color fg, Color bg) in textPairs) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
      }
    });

    test('komponen non-teks memenuhi 3:1', () {
      expect(contrast(AppColors.primary, AppColors.background), greaterThanOrEqualTo(3.0));
      expect(contrast(AppColors.borderStrong, AppColors.background), greaterThanOrEqualTo(3.0));
      expect(contrast(AppColors.deep, AppColors.background), greaterThanOrEqualTo(3.0));
    });

    test('pasangan yang dilarang untuk teks memang di bawah 4,5:1', () {
      expect(contrast(AppColors.white, AppColors.primary), lessThan(4.5));
      expect(contrast(AppColors.white, AppColors.warning), lessThan(4.5));
      expect(contrast(AppColors.success, AppColors.successTint), lessThan(4.5));
      expect(contrast(AppColors.light, AppColors.background), lessThan(3.0));
    });

    testWidgets('teks bantuan OptionTile tidak memakai hijau di atas tint hijau', (
      WidgetTester tester,
    ) async {
      for (final OptionVisual visual in OptionVisual.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: OptionTile(letter: 'A', text: 'Pilihan', visual: visual, onTap: () {}),
            ),
          ),
        );
        final Material surface = tester.widget<Material>(
          find.descendant(of: find.byType(OptionTile), matching: find.byType(Material)).first,
        );
        for (final Text text in tester.widgetList<Text>(find.byType(Text))) {
          final Color color = text.style?.color ?? AppColors.textPrimary;
          expect(
            contrast(color, surface.color!),
            greaterThanOrEqualTo(4.5),
            reason: '${visual.name}: "${text.data}"',
          );
        }
      }
    });
  });

  group('tipografi', () {
    final Map<String, (TextStyle, double, double, FontWeight)> scale =
        <String, (TextStyle, double, double, FontWeight)>{
          'display': (AppText.display, 32, 40, FontWeight.w800),
          'pageTitle': (AppText.pageTitle, 24, 32, FontWeight.w700),
          'sectionTitle': (AppText.sectionTitle, 18, 26, FontWeight.w700),
          'cardTitle': (AppText.cardTitle, 16, 24, FontWeight.w600),
          'bodyLarge': (AppText.bodyLarge, 16, 24, FontWeight.w400),
          'body': (AppText.body, 14, 22, FontWeight.w400),
          'caption': (AppText.caption, 12, 16, FontWeight.w500),
          'button': (AppText.button, 14, 20, FontWeight.w600),
          'measurementValue': (AppText.measurementValue, 20, 24, FontWeight.w700),
          'measurementHero': (AppText.measurementHero, 28, 32, FontWeight.w700),
          'measurementUnit': (AppText.measurementUnit, 12, 16, FontWeight.w500),
        };

    for (final MapEntry<String, (TextStyle, double, double, FontWeight)> entry in scale.entries) {
      test('${entry.key} memakai ukuran, tinggi baris, dan berat sesuai skala', () {
        final (TextStyle style, double size, double lineHeight, FontWeight weight) = entry.value;
        expect(style.fontFamily, 'PlusJakartaSans');
        expect(style.fontSize, size);
        expect(style.fontSize! * style.height!, closeTo(lineHeight, 1e-9));
        expect(style.fontWeight, weight);
        expect(style.fontSize, greaterThanOrEqualTo(12));
      });
    }

    test('nilai ukur memakai angka tabular', () {
      expect(AppText.measurementValue.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(AppText.measurementHero.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    test('wordmark memakai gaya display, Deep Blue, letterSpacing 2', () {
      expect(AppText.wordmark.fontSize, AppText.display.fontSize);
      expect(AppText.wordmark.fontWeight, AppText.display.fontWeight);
      expect(AppText.wordmark.color, AppColors.deep);
      expect(AppText.wordmark.letterSpacing, 2);
    });
  });

  group('token dasar', () {
    test('spacing berbasis 4 dp', () {
      expect(
        <double>[
          AppSpacing.xxs,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xxxl,
          AppSpacing.huge,
          AppSpacing.giant,
        ],
        <double>[2, 4, 8, 12, 16, 20, 24, 32, 48, 64],
      );
    });

    test('radius', () {
      expect(
        <double>[
          AppRadius.xs,
          AppRadius.sm,
          AppRadius.md,
          AppRadius.lg,
          AppRadius.xl,
          AppRadius.pill,
        ],
        <double>[6, 10, 14, 20, 28, 999],
      );
    });

    test('ukuran komponen', () {
      expect(AppSizes.touchMin, 48);
      expect(AppSizes.buttonHeight, 48);
      expect(AppSizes.buttonHeightLarge, 56);
      expect(<double>[AppSizes.iconSm, AppSizes.iconMd, AppSizes.iconLg], <double>[20, 24, 32]);
      expect(AppSizes.chipHeight, 40);
      expect(AppSizes.sliderThumb, 24);
      expect(AppSizes.sliderTrack, 6);
      expect(AppSizes.bottomNav, 72);
      expect(AppSizes.navRail, 80);
      expect(AppSizes.appBar, 56);
      expect(AppSizes.canvasMinHeight, 240);
      expect(AppSizes.logoHeader, 32);
      expect(AppSizes.logoMin, 28);
      expect(AppSizes.logoSafeArea, 12);
    });

    test('breakpoint', () {
      expect(AppBreakpoints.medium, 600);
      expect(AppBreakpoints.expanded, 840);
    });

    test('motion dan reduced motion', () {
      expect(AppMotion.instant, Duration.zero);
      expect(AppMotion.fast, const Duration(milliseconds: 120));
      expect(AppMotion.normal, const Duration(milliseconds: 200));
      expect(AppMotion.slow, const Duration(milliseconds: 320));
      expect(AppMotion.page, const Duration(milliseconds: 280));
      expect(AppMotion.fastCurve, Curves.easeOut);
      expect(AppMotion.normalCurve, Curves.easeInOutCubic);
      expect(AppMotion.slowCurve, Curves.easeOutCubic);
      expect(AppMotion.pageCurve, Curves.fastOutSlowIn);
      expect(AppMotion.resolve(AppMotion.slow, reducedMotion: true), Duration.zero);
      expect(AppMotion.resolve(AppMotion.slow, reducedMotion: false), AppMotion.slow);
    });

    test('bayangan memakai Deep Blue dengan alpha rendah', () {
      expect(AppShadows.level0, isEmpty);
      final List<(List<BoxShadow>, double, double, double)> levels =
          <(List<BoxShadow>, double, double, double)>[
            (AppShadows.level1, 8, 2, 0.08),
            (AppShadows.level2, 16, 4, 0.12),
            (AppShadows.level3, 24, 8, 0.16),
          ];
      for (final (List<BoxShadow> shadows, double blur, double dy, double alpha) in levels) {
        expect(shadows, hasLength(1));
        expect(shadows.single.blurRadius, blur);
        expect(shadows.single.offset, Offset(0, dy));
        expect(shadows.single.color.a, closeTo(alpha, 0.003));
        expect(shadows.single.color.withValues(alpha: 1), AppColors.deep);
      }
    });
  });

  group('tema', () {
    final ThemeData theme = AppTheme.light();

    test('tombol utama: latar Deep Blue dan teks putih, bukan Primary Blue', () {
      final ButtonStyle style = theme.filledButtonTheme.style!;
      expect(style.backgroundColor!.resolve(<WidgetState>{}), AppColors.deep);
      expect(style.foregroundColor!.resolve(<WidgetState>{}), AppColors.white);
      expect(style.backgroundColor!.resolve(<WidgetState>{WidgetState.pressed}), AppColors.blue800);
      expect(
        style.backgroundColor!.resolve(<WidgetState>{WidgetState.disabled}),
        AppColors.disabledFill,
      );
      expect(
        style.foregroundColor!.resolve(<WidgetState>{WidgetState.disabled}),
        AppColors.disabledText,
      );
      expect(style.minimumSize!.resolve(<WidgetState>{})!.height, AppSizes.buttonHeight);
    });

    test('tombol tonal: latar ice, teks deep', () {
      final ButtonStyle style = AppButtons.tonal();
      expect(style.backgroundColor!.resolve(<WidgetState>{}), AppColors.ice);
      expect(style.foregroundColor!.resolve(<WidgetState>{}), AppColors.deep);
      expect(
        style.backgroundColor!.resolve(<WidgetState>{WidgetState.disabled}),
        AppColors.disabledFill,
      );
    });

    test('tombol outline: garis primary 1,5 dp, teks deep', () {
      final ButtonStyle style = theme.outlinedButtonTheme.style!;
      final BorderSide side = style.side!.resolve(<WidgetState>{})!;
      expect(side.color, AppColors.primary);
      expect(side.width, 1.5);
      expect(style.foregroundColor!.resolve(<WidgetState>{}), AppColors.deep);
    });

    test('tombol teks dan ikon memenuhi target sentuh 48 dp', () {
      expect(theme.textButtonTheme.style!.minimumSize!.resolve(<WidgetState>{})!.height, 48);
      expect(
        theme.iconButtonTheme.style!.minimumSize!.resolve(<WidgetState>{}),
        const Size(48, 48),
      );
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
    });

    test('slider: track aktif primary, tidak aktif light, thumb deep', () {
      expect(theme.sliderTheme.activeTrackColor, AppColors.primary);
      expect(theme.sliderTheme.inactiveTrackColor, AppColors.light);
      expect(theme.sliderTheme.thumbColor, AppColors.deep);
      expect(theme.sliderTheme.trackHeight, AppSizes.sliderTrack);
    });

    test('navigasi, kartu, dan teks memakai token', () {
      expect(theme.navigationBarTheme.height, AppSizes.bottomNav);
      expect(theme.navigationBarTheme.indicatorColor, AppColors.ice);
      expect(theme.navigationRailTheme.minWidth, AppSizes.navRail);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.deep);
      expect(theme.colorScheme.onPrimary, AppColors.white);
      final RoundedRectangleBorder card = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, BorderRadius.circular(AppRadius.lg));
      expect(card.side.color, AppColors.border);
      expect(theme.textTheme.bodyMedium!.fontFamily, AppText.fontFamily);
      expect(theme.textTheme.bodyMedium!.fontSize, AppText.body.fontSize);
      expect(theme.textTheme.labelLarge!.fontWeight, AppText.button.fontWeight);
      expect(theme.appBarTheme.toolbarHeight, AppSizes.appBar);
    });
  });

  group('OrganicBackground', () {
    bool isWhite(Rgb c) => c.r >= 254 && c.g >= 254 && c.b >= 254;

    Future<Pixels> render(WidgetTester tester, OrganicIntensity intensity, ui.Size size) =>
        renderPainter(tester, _OnWhite(OrganicPainter(intensity)), size);

    double topExtent(Pixels p) {
      for (int x = 0; x < p.width; x++) {
        if (!isWhite(p.at(ui.Offset(x.toDouble(), 0)))) return (p.width - x) / p.width;
      }
      return 0;
    }

    double rightExtent(Pixels p) {
      for (int y = p.height - 1; y >= 0; y--) {
        if (!isWhite(p.at(ui.Offset(p.width - 1.0, y.toDouble())))) return (y + 1) / p.height;
      }
      return 0;
    }

    double bottomExtent(Pixels p) {
      for (int x = p.width - 1; x >= 0; x--) {
        if (!isWhite(p.at(ui.Offset(x.toDouble(), p.height - 1.0)))) return (x + 1) / p.width;
      }
      return 0;
    }

    double leftExtent(Pixels p) {
      for (int y = 0; y < p.height; y++) {
        if (!isWhite(p.at(ui.Offset(0, y.toDouble())))) return (p.height - y) / p.height;
      }
      return 0;
    }

    testWidgets('hanya warna monokromatik biru, tanpa merah muda', (WidgetTester tester) async {
      for (final OrganicIntensity intensity in OrganicIntensity.values) {
        final Pixels p = await render(tester, intensity, const ui.Size(412, 915));
        final int offPalette = p.count(
          ui.Rect.fromLTWH(0, 0, p.width.toDouble(), p.height.toDouble()),
          (Rgb c) => !isWhite(c) && (c.r > c.g + 1 || c.g > c.b + 1),
        );
        expect(offPalette, 0, reason: intensity.name);
        final int tinted = p.count(
          ui.Rect.fromLTWH(0, 0, p.width.toDouble(), p.height.toDouble()),
          (Rgb c) => !isWhite(c),
        );
        expect(tinted, greaterThan(1000), reason: intensity.name);
      }
    });

    testWidgets(
      'intensitas penuh: kanan-atas ±35–45% lebar dan ±25% tinggi, kiri-bawah lebih kecil',
      (WidgetTester tester) async {
        final Pixels p = await render(tester, OrganicIntensity.full, const ui.Size(412, 915));
        expect(topExtent(p), inInclusiveRange(0.35, 0.46));
        expect(rightExtent(p), inInclusiveRange(0.2, 0.3));
        expect(bottomExtent(p), inInclusiveRange(0.25, 0.32));
        expect(leftExtent(p), inInclusiveRange(0.15, 0.22));
        expect(
          isWhite(p.at(const ui.Offset(206, 457))),
          isTrue,
          reason: 'area konten tengah tetap putih',
        );
        expect(isWhite(p.at(const ui.Offset(0, 0))), isTrue);
        expect(isWhite(p.at(const ui.Offset(411, 914))), isTrue);
        final Rgb topRight = p.at(const ui.Offset(408, 4));
        expect(blueness(topRight), greaterThan(150), reason: 'sudut kanan-atas bergradien biru');
      },
    );

    testWidgets('ukuran bentuk mengikuti persentase layar', (WidgetTester tester) async {
      final Pixels phone = await render(tester, OrganicIntensity.full, const ui.Size(360, 800));
      final Pixels tablet = await render(tester, OrganicIntensity.full, const ui.Size(1280, 800));
      expect(topExtent(phone), closeTo(topExtent(tablet), 0.02));
      expect(rightExtent(phone), closeTo(rightExtent(tablet), 0.02));
      expect(bottomExtent(phone), closeTo(bottomExtent(tablet), 0.02));
    });

    testWidgets('intensitas menurun: penuh > sedang > ringan', (WidgetTester tester) async {
      const ui.Size size = ui.Size(412, 915);
      final Pixels full = await render(tester, OrganicIntensity.full, size);
      final Pixels medium = await render(tester, OrganicIntensity.medium, size);
      final Pixels light = await render(tester, OrganicIntensity.light, size);
      final ui.Rect all = ui.Rect.fromLTWH(0, 0, size.width, size.height);
      final int f = full.count(all, (Rgb c) => !isWhite(c));
      final int m = medium.count(all, (Rgb c) => !isWhite(c));
      final int l = light.count(all, (Rgb c) => !isWhite(c));
      expect(f, greaterThan(m));
      expect(m, greaterThan(l));
    });

    testWidgets('tidak dianimasikan, dibungkus RepaintBoundary, dan tidak terbaca pembaca layar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(textDirection: TextDirection.ltr, child: OrganicBackground()),
      );
      expect(
        find.descendant(of: find.byType(OrganicBackground), matching: find.byType(RepaintBoundary)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(OrganicBackground),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        const OrganicPainter(
          OrganicIntensity.full,
        ).shouldRepaint(const OrganicPainter(OrganicIntensity.full)),
        isFalse,
      );
    });
  });
}
