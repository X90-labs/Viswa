import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app/core/design/app_colors.dart';
import 'package:app/core/strings.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/materials/presentation/materials_screen.dart';
import 'package:app/features/onboarding/splash_screen.dart';
import 'package:app/features/question_bank/presentation/question_bank_screen.dart';
import 'package:app/shared/widgets/organic_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fonts.dart';
import '../helpers/memory_asset_bundle.dart';
import '../helpers/render_helpers.dart';

double _channel(int v) {
  final double c = v / 255;
  return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _luminanceRgb(Rgb c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

double _luminanceColor(Color c) =>
    _luminanceRgb((r: (c.r * 255).round(), g: (c.g * 255).round(), b: (c.b * 255).round()));

double _ratio(double a, double b) => (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);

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

bool _opaque(Color? c) => c != null && c.a >= 0.999;

bool _coversBackground(Widget w) {
  if (w is ColoredBox) return _opaque(w.color);
  if (w is DecoratedBox) {
    final Decoration d = w.decoration;
    if (d is BoxDecoration) {
      if (_opaque(d.color)) return true;
      final Gradient? g = d.gradient;
      if (g != null && g.colors.every(_opaque)) return true;
    }
    if (d is ShapeDecoration) return _opaque(d.color);
    return false;
  }
  if (w is Material) {
    if (w.type == MaterialType.transparency) return false;
    return w.color == null || _opaque(w.color);
  }
  if (w is PhysicalModel) return _opaque(w.color);
  if (w is PhysicalShape) return _opaque(w.color);
  return false;
}

class _Violation {
  _Violation(this.text, this.ratio, this.required);

  final String text;
  final double ratio;
  final double required;

  @override
  String toString() =>
      '"$text" ${ratio.toStringAsFixed(2)}:1 (butuh ${required.toStringAsFixed(1)}:1)';
}

Future<List<_Violation>> _auditScreen(WidgetTester tester, Finder screen) async {
  final Finder organicFinder = find.descendant(
    of: screen,
    matching: find.byWidgetPredicate((Widget w) => w is CustomPaint && w.painter is OrganicPainter),
  );
  expect(organicFinder, findsOneWidget, reason: 'layar ini seharusnya memakai latar organik');
  final Element organic = organicFinder.evaluate().single;
  final OrganicPainter painter = (organic.widget as CustomPaint).painter! as OrganicPainter;
  final RenderBox organicBox = organic.renderObject! as RenderBox;
  final Offset origin = organicBox.localToGlobal(Offset.zero);
  final Size size = organicBox.size;
  final Pixels backdrop = await renderPainter(tester, _OnWhite(painter), size);

  Element? stack;
  if ((organic.widget as CustomPaint).child == null ||
      find
          .ancestor(of: organicFinder, matching: find.byType(OrganicBackground))
          .evaluate()
          .isNotEmpty) {
    organic.visitAncestorElements((Element e) {
      if (e.widget is Stack) {
        stack = e;
        return false;
      }
      return true;
    });
  } else {
    stack = organic;
  }
  expect(stack, isNotNull);

  final List<_Violation> violations = <_Violation>[];
  final Finder paragraphs = find.descendant(
    of: find.byElementPredicate((Element e) => identical(e, stack)),
    matching: find.byType(RichText),
  );
  for (final Element element in paragraphs.evaluate()) {
    bool covered = false;
    bool isIcon = false;
    element.visitAncestorElements((Element e) {
      if (identical(e, stack)) return false;
      if (e.widget is Icon) isIcon = true;
      if (_coversBackground(e.widget)) {
        covered = true;
        return false;
      }
      return true;
    });
    if (covered) continue;

    final RenderParagraph paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.attached || paragraph.size.isEmpty) continue;
    final TextStyle? style = paragraph.text.style;
    final Color? color = style?.color;
    if (color == null || color.a < 0.5) continue;
    final double fontSize = paragraph.textScaler.scale(style?.fontSize ?? 14);
    final bool bold = (style?.fontWeight?.value ?? 400) >= 700;
    final bool large = isIcon || fontSize >= 24 || (bold && fontSize >= 18.66);
    final double required = large ? 3.0 : 4.5;

    final String plain = paragraph.text.toPlainText();
    final List<TextBox> boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: plain.length),
    );
    final Offset paragraphOrigin = paragraph.localToGlobal(Offset.zero) - origin;
    final double fg = _luminanceColor(color);
    double worst = double.infinity;
    for (final TextBox box in boxes) {
      final Rect local = box.toRect().shift(paragraphOrigin).intersect(Offset.zero & size);
      if (local.isEmpty) continue;
      for (int y = local.top.floor(); y < local.bottom.ceil(); y += 2) {
        for (int x = local.left.floor(); x < local.right.ceil(); x += 2) {
          final double r = _ratio(
            fg,
            _luminanceRgb(backdrop.at(Offset(x.toDouble(), y.toDouble()))),
          );
          if (r < worst) worst = r;
        }
      }
    }
    if (worst == double.infinity) continue;
    if (worst < required) {
      violations.add(_Violation(plain, worst, required));
    }
  }
  final Finder images = find.descendant(
    of: find.byElementPredicate((Element e) => identical(e, stack)),
    matching: find.byType(Image),
  );
  final double white = _luminanceColor(AppColors.background);
  for (final Element element in images.evaluate()) {
    bool covered = false;
    element.visitAncestorElements((Element e) {
      if (identical(e, stack)) return false;
      if (_coversBackground(e.widget)) {
        covered = true;
        return false;
      }
      return true;
    });
    if (covered) continue;
    final RenderBox box = element.renderObject! as RenderBox;
    if (!box.hasSize || box.size.isEmpty) continue;
    final Rect local = (box.localToGlobal(Offset.zero) & box.size)
        .shift(-origin)
        .intersect(Offset.zero & size);
    if (local.isEmpty) continue;
    double worst = 1;
    for (int y = local.top.floor(); y < local.bottom.ceil(); y += 2) {
      for (int x = local.left.floor(); x < local.right.ceil(); x += 2) {
        final double r = _ratio(
          white,
          _luminanceRgb(backdrop.at(Offset(x.toDouble(), y.toDouble()))),
        );
        if (r > worst) worst = r;
      }
    }
    if (worst > 1.2) {
      String name = 'gambar';
      element.visitAncestorElements((Element e) {
        if (e.widget is Semantics && (e.widget as Semantics).properties.label != null) {
          name = (e.widget as Semantics).properties.label!;
          return false;
        }
        return true;
      });
      violations.add(_Violation('$name di atas biru pekat (putih:latar)', worst, 1.2));
    }
  }
  return violations;
}

Future<List<String>> _auditScrolling(WidgetTester tester, Finder screen) async {
  final List<String> found = <String>[];
  for (final _Violation v in await _auditScreen(tester, screen)) {
    found.add('awal: $v');
  }
  final Finder scrollables = find.descendant(of: screen, matching: find.byType(Scrollable));
  for (final Element element in scrollables.evaluate().toList()) {
    final ScrollableState state = (element as StatefulElement).state as ScrollableState;
    if (state.axisDirection != AxisDirection.down) continue;
    final ScrollPosition position = state.position;
    if (position.maxScrollExtent <= 0) continue;
    for (double offset = 0; offset <= position.maxScrollExtent + 1; offset += 12) {
      position.jumpTo(math.min(offset, position.maxScrollExtent));
      await tester.pump();
      for (final _Violation v in await _auditScreen(tester, screen)) {
        found.add('gulir ${position.pixels.toStringAsFixed(0)}: $v');
      }
    }
    position.jumpTo(0);
    await tester.pump();
  }
  return found;
}

const List<(ui.Size, double)> _configs = <(ui.Size, double)>[
  (ui.Size(320, 568), 1.0),
  (ui.Size(320, 568), 2.0),
  (ui.Size(640, 360), 1.0),
  (ui.Size(800, 360), 2.0),
  (ui.Size(915, 412), 1.3),
  (ui.Size(360, 800), 2.0),
  (ui.Size(412, 915), 1.0),
  (ui.Size(412, 915), 1.5),
  (ui.Size(800, 360), 1.0),
  (ui.Size(800, 1280), 1.0),
  (ui.Size(1280, 800), 2.0),
];

MemoryAssetBundle _withMaterials() => projectBundle(
  extra: <String, Object>{
    'assets/materials/ppt/manifest.json': materialManifestJson(
      items: <Map<String, Object?>>[
        materialItem(id: 'gelombang', title: 'Gelombang Bunyi dan Karakteristiknya', pages: 2),
      ],
    ),
    'assets/materials/ppt/gelombang/slide-001.png': kTinyPng,
    'assets/materials/ppt/gelombang/slide-002.png': kTinyPng,
  },
);

void main() {
  setUpAll(loadAppFonts);

  for (final (ui.Size size, double scale) in _configs) {
    final String label =
        '${size.width.toInt()}×${size.height.toInt()} teks ${(scale * 100).round()}%';

    testWidgets('splash: teks di atas bentuk organik cukup kontras ($label)', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: size, textScale: scale, skipSplash: false);
      await tester.pump(const Duration(milliseconds: 100));
      final List<String> violations = await _auditScrolling(tester, find.byType(SplashGate));
      expect(violations, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      await settleFrames(tester);
    });

    testWidgets('beranda: teks di atas bentuk organik cukup kontras ($label)', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: size, textScale: scale);
      await settleFrames(tester);
      final List<String> violations = await _auditScrolling(tester, find.byType(HomeScreen));
      expect(violations, isEmpty);
    });

    testWidgets('daftar materi: teks di atas bentuk organik cukup kontras ($label)', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: size, textScale: scale, bundle: _withMaterials());
      await openTab(tester, AppStrings.navMaterials);
      final List<String> violations = await _auditScrolling(tester, find.byType(MaterialsScreen));
      expect(violations, isEmpty);
    });

    testWidgets('daftar bank soal: teks di atas bentuk organik cukup kontras ($label)', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size: size, textScale: scale);
      await openTab(tester, AppStrings.navQuestions);
      final List<String> violations = await _auditScrolling(
        tester,
        find.byType(QuestionBankScreen),
      );
      expect(violations, isEmpty);
    });
  }

  testWidgets('audit mendeteksi teks Primary Blue di atas bentuk organik', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const ui.Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stack(
            children: <Widget>[
              Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.full)),
              Positioned(
                right: 4,
                top: 4,
                child: Text(
                  'Label kecil',
                  style: TextStyle(fontSize: 12, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final List<_Violation> violations = await _auditScreen(tester, find.byType(Scaffold));
    expect(violations, hasLength(1));
    expect(violations.single.text, 'Label kecil');
  });
}
