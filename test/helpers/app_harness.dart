import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/app/app.dart';
import 'package:app/app/app_services.dart';
import 'package:app/app/shell/app_shell.dart';
import 'package:app/features/question_bank/domain/quiz_models.dart';
import 'package:app/features/role/domain/teacher_access.dart';
import 'package:app/features/role/domain/user_role.dart';
import 'package:app/features/virtual_lab/engine/experiment_controller.dart';
import 'package:app/features/onboarding/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_audio_engine.dart';
import 'fake_clock.dart';
import 'fake_sfx_engine.dart';
import 'memory_asset_bundle.dart';

Map<String, Object> projectAssets() {
  final Map<String, Object> files = <String, Object>{};
  for (final FileSystemEntity entity in Directory('assets').listSync(recursive: true)) {
    if (entity is! File) continue;
    final String path = entity.path.replaceAll('\\', '/');
    if (path.endsWith('.ttf') || path.endsWith('OFL.txt')) continue;
    files[path] = path.endsWith('.json') ? entity.readAsStringSync() : entity.readAsBytesSync();
  }
  return files;
}

MemoryAssetBundle projectBundle({Map<String, Object> extra = const <String, Object>{}}) {
  return MemoryAssetBundle(<String, Object>{...projectAssets(), ...extra});
}

class AppHandle {
  AppHandle(this.services, this.audio, this.sfx, this.clock);

  final AppServices services;
  final FakeAudioEngine audio;
  final FakeSfxEngine sfx;
  final FakeClock clock;
}

const String kTestTeacherCode = 'kode-uji-guru';

Future<AppHandle> pumpApp(
  WidgetTester tester, {
  MemoryAssetBundle? bundle,
  ui.Size size = const ui.Size(412, 915),
  double textScale = 1.0,
  FakeAudioEngine? audio,
  Widget? home,
  bool skipSplash = true,
  UserRole? role,
  FakeClock? clock,
  FakeSfxEngine? sfx,
  QuizConfig? quizConfig,
  TeacherAccessCodeVerifier? teacherVerifier,
  Duration teacherMinCheck = Duration.zero,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final FakeAudioEngine engine = audio ?? FakeAudioEngine();
  final FakeClock fakeClock = clock ?? FakeClock();
  final FakeSfxEngine fakeSfx = sfx ?? FakeSfxEngine();
  final AppServices services = AppServices(
    bundle: bundle ?? projectBundle(),
    audioEngineFactory: () => engine,
    sfxEngine: fakeSfx,
    clock: fakeClock,
    quizConfig: quizConfig ?? const QuizConfig(timeoutNotice: Duration.zero),
    teacherVerifier: teacherVerifier ?? ConfiguredCodeVerifier(kTestTeacherCode),
    teacherMinCheck: teacherMinCheck,
  );
  final UserRole? effectiveRole = role ?? (home == null && skipSplash ? UserRole.student : null);
  if (effectiveRole == UserRole.teacher) services.roleSession.enterTeacher();
  if (effectiveRole == UserRole.student) services.roleSession.enterStudent();
  await tester.pumpWidget(
    ViswaApp(
      services: services,
      home: home ?? (skipSplash ? const AppShell() : const SplashGate()),
    ),
  );
  await tester.pump();
  await tester.pump();
  return AppHandle(services, engine, fakeSfx, fakeClock);
}

Future<void> settleFrames(WidgetTester tester, {int frames = 4}) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

ExperimentController labOf(WidgetTester tester) => ShellActions.of(
  tester.element(
    find.byType(NavigationBar).evaluate().isNotEmpty
        ? find.byType(NavigationBar)
        : find.byType(NavigationRail),
  ),
).lab;

Future<void> openTab(WidgetTester tester, String label) async {
  final Finder bar = find.byType(NavigationBar).evaluate().isNotEmpty
      ? find.descendant(of: find.byType(NavigationBar), matching: find.text(label))
      : find.descendant(of: find.byType(NavigationRail), matching: find.text(label));
  await tester.tap(bar.first);
  await tester.pump();
  await settleFrames(tester);
}
