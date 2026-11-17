import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_initializer.dart';
import '../../app/app_services.dart';
import '../../app/shell/app_shell.dart';
import '../../core/assets.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/layout/window_class.dart';
import '../../core/strings.dart';
import '../../shared/widgets/brand_logos.dart';
import '../../shared/widgets/organic_background.dart';
import '../../shared/widgets/state_views.dart';

enum _Phase { loading, ready, failed }

class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    this.minDuration = const Duration(milliseconds: 600),
    this.timeout = const Duration(seconds: 8),
    this.destination = const AppShell(),
  });

  final Duration minDuration;
  final Duration timeout;
  final Widget destination;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  _Phase _phase = _Phase.loading;
  Object? _error;
  bool _started = false;
  int _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    for (final String asset in <String>[AppAssets.logo, AppAssets.logoUnesa]) {
      unawaited(
        precacheImage(
          AssetImage(asset, bundle: AppScope.read(context).bundle),
          context,
          onError: (Object error, StackTrace? stack) => debugPrint('Pramuat $asset gagal: $error'),
        ),
      );
    }
    _start();
  }

  void _start() {
    final int generation = ++_generation;
    final AppServices services = AppScope.read(context);
    if (_phase != _Phase.loading) setState(() => _phase = _Phase.loading);
    Future.wait<Object?>(<Future<Object?>>[
          AppInitializer(services).run(),
          Future<void>.delayed(widget.minDuration),
        ])
        .timeout(widget.timeout)
        .then<void>(
          (List<Object?> _) {
            if (!mounted || generation != _generation) return;
            setState(() => _phase = _Phase.ready);
          },
          onError: (Object error, StackTrace stack) {
            if (!mounted || generation != _generation) return;
            setState(() {
              _error = error;
              _phase = _Phase.failed;
            });
          },
        );
  }

  String _detail() {
    final Object? error = _error;
    if (error is TimeoutException) {
      return 'Persiapan melebihi ${widget.timeout.inSeconds} detik.';
    }
    return '${error.runtimeType}: $error';
  }

  @override
  Widget build(BuildContext context) {
    final Widget child;
    switch (_phase) {
      case _Phase.ready:
        child = KeyedSubtree(key: const ValueKey<String>('ready'), child: widget.destination);
      case _Phase.failed:
        child = _SplashFailure(
          key: const ValueKey<String>('failed'),
          detail: _detail(),
          onRetry: _start,
        );
      case _Phase.loading:
        child = const _SplashView(key: ValueKey<String>('loading'));
    }
    return AnimatedSwitcher(
      duration: AppMotion.resolve(AppMotion.page, reducedMotion: context.reducedMotion),
      child: child,
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        container: true,
        liveRegion: true,
        label: '${AppStrings.appName}, ${AppStrings.tagline}. Sedang menyiapkan aplikasi.',
        child: Stack(
          children: <Widget>[
            const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.full)),
            SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool short = constraints.maxHeight < 480;
                  final double gutter = short ? AppSpacing.lg : AppSpacing.xxl;
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: EdgeInsets.all(gutter),
                          child: Column(
                            children: <Widget>[
                              const Spacer(flex: 3),
                              BrandLockup(height: short ? 72 : 96),
                              const SizedBox(height: AppSpacing.lg),
                              ExcludeSemantics(
                                child: Column(
                                  children: <Widget>[
                                    const Text(AppStrings.appName, style: AppText.wordmark),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      AppStrings.tagline,
                                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: gutter),
                              const SizedBox(
                                width: 160,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
                                  child: LinearProgressIndicator(),
                                ),
                              ),
                              const Spacer(flex: 3),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashFailure extends StatelessWidget {
  const _SplashFailure({super.key, required this.detail, required this.onRetry});

  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ErrorState(
          title: 'Aplikasi belum siap',
          message: 'Terjadi kendala saat menyiapkan aplikasi. Coba lagi.',
          detail: detail,
          onRetry: onRetry,
        ),
      ),
    );
  }
}
