import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const bool exerciseAudio = bool.fromEnvironment('VISWA_IT_AUDIO');
const bool takeScreenshots = bool.fromEnvironment('VISWA_IT_SCREENSHOTS');
const String homeGreeting = 'Halo! Siap eksplorasi bunyi?';
const String teacherGreeting = 'Halo, Guru! Siap mendampingi kelas?';
const String welcomeHeading = 'Selamat Datang di VisWa!';
const String teacherTestCode = String.fromEnvironment('VISWA_IT_TEACHER_CODE');

class Device {
  Device(this.tester, this.binding);

  final WidgetTester tester;
  final IntegrationTestWidgetsFlutterBinding binding;

  Future<void> prepareScreenshots() async {
    if (takeScreenshots && defaultTargetPlatform == TargetPlatform.android) {
      await binding.convertFlutterSurfaceToImage();
    }
  }

  Future<void> settle([Duration wait = const Duration(milliseconds: 400)]) async {
    final DateTime end = DateTime.now().add(wait);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 16));
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  Future<void> waitFor(Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
    final DateTime end = DateTime.now().add(timeout);
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        throw TestFailure('Tidak muncul dalam ${timeout.inSeconds} detik: $finder');
      }
      await tester.pump(const Duration(milliseconds: 50));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<void> enterStudent() async {
    await waitFor(find.text(welcomeHeading));
    await press(find.text('Masuk sebagai Murid'));
    await waitFor(find.text(homeGreeting));
  }

  Future<void> enterTeacher(String code) async {
    await waitFor(find.text(welcomeHeading));
    await press(find.text('Masuk sebagai Guru'));
    await waitFor(find.byType(TextField));
    await tester.enterText(find.byType(TextField), code);
    await tester.pump();
    await press(find.text('Masuk'));
    await waitFor(find.text(teacherGreeting));
  }

  Future<void> shot(String name) async {
    if (!takeScreenshots) return;
    await settle(const Duration(milliseconds: 300));
    await binding.takeScreenshot(name);
  }

  Finder navItem(String label) {
    final Finder bar = find.byType(NavigationBar);
    final Finder rail = find.byType(NavigationRail);
    return find
        .descendant(of: bar.evaluate().isNotEmpty ? bar : rail, matching: find.text(label))
        .first;
  }

  Future<void> press(Finder finder, {Finder? scrollable}) async {
    if (finder.evaluate().isEmpty && scrollable != null) {
      await tester.scrollUntilVisible(finder, 120, scrollable: scrollable);
      await settle(const Duration(milliseconds: 150));
    }
    final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final Rect rect = tester.getRect(finder.first);
    final EdgeInsets inset = MediaQuery.paddingOf(tester.element(finder.first));
    final Rect visible = Rect.fromLTRB(0, inset.top, screen.width, screen.height - inset.bottom);
    if (!visible.contains(rect.topLeft) || !visible.contains(rect.bottomRight)) {
      await tester.ensureVisible(finder.first);
      await settle(const Duration(milliseconds: 150));
    }
    await tester.tap(finder.first);
  }

  Future<void> doubleTapAt(Offset position) async {
    await tester.tapAt(position);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await tester.tapAt(position);
    await tester.pump();
  }

  Future<Map<String, Object?>> readJson(String asset) async =>
      jsonDecode(await rootBundle.loadString(asset)) as Map<String, Object?>;

  Future<List<Map<String, Object?>>> materialItems(String kind) async {
    final Map<String, Object?> manifest = await readJson('assets/materials/$kind/manifest.json');
    return (manifest['items']! as List<Object?>).cast<Map<String, Object?>>();
  }
}
