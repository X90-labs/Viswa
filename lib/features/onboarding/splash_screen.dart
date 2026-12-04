import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_initializer.dart';
import '../../app/app_services.dart';
import '../../app/role_gate.dart';
import '../../core/assets.dart';
import '../../core/audio/sfx.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/layout/window_class.dart';
import '../../core/strings.dart';
import '../../shared/widgets/brand_logos.dart';
import '../../shared/widgets/organic_background.dart';
import '../../shared/widgets/state_views.dart';
import '../../shared/widgets/wave_motion.dart';

enum _Phase { loading, ready, failed }

class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    this.introDuration = const Duration(milliseconds: 2200),
    this.reducedIntroDuration = const Duration(milliseconds: 700),
    this.timeout = const Duration(seconds: 8),
    this.destination = const RoleGate(),
  });

  final Duration introDuration;
  final Duration reducedIntroDuration;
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
    final AppServices services = AppScope.read(context);
    for (final String asset in <String>[
      AppAssets.logo,
      AppAssets.logoUnesa,
      AppAssets.avatarTeacher,
      AppAssets.avatarStudent,
    ]) {
      unawaited(
        precacheImage(
          AssetImage(asset, bundle: services.bundle),
          context,
          onError: (Object error, StackTrace? stack) => debugPrint('Pramuat $asset gagal: $error'),
        ),
      );
    }
    unawaited(services.sfx.play(SfxEvent.intro));
    _start();
  }

  Duration get _intro => context.reducedMotion ? widget.reducedIntroDuration : widget.introDuration;

  void _start() {
    final int generation = ++_generation;
    final AppServices services = AppScope.read(context);
    if (_phase != _Phase.loading) setState(() => _phase = _Phase.loading);
    final Completer<void> firstFrame = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!firstFrame.isCompleted) firstFrame.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    Future.wait<Object?>(<Future<Object?>>[
          AppInitializer(services).run(),
          firstFrame.future.then<void>((void _) => Future<void>.delayed(_intro)),
        ])
        .timeout(widget.timeout)
        .then<void>(
          (List<Object?> _) {
            if (!mounted || generation != _generation) return;
            unawaited(services.sfx.play(SfxEvent.transition));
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
        child = _SplashView(key: const ValueKey<String>('loading'), duration: _intro);
    }
    return AnimatedSwitcher(
      duration: AppMotion.resolve(AppMotion.page, reducedMotion: context.reducedMotion),
      child: child,
    );
  }
}

class _SplashView extends StatefulWidget {
  const _SplashView({super.key, required this.duration});

  final Duration duration;

  @override
  State<_SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<_SplashView> with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion) {
      _reveal.value = 1;
    } else {
      _reveal.forward();
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _wave.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end, Curve curve) => CurvedAnimation(
    parent: _reveal,
    curve: Interval(begin, end, curve: curve),
  );

  @override
  Widget build(BuildContext context) {
    final Animation<double> logoIn = _interval(0.05, 0.55, Curves.easeOutCubic);
    final Animation<double> textIn = _interval(0.35, 0.80, Curves.easeOutCubic);
    return Scaffold(
      body: Semantics(
        container: true,
        liveRegion: true,
        label: '${AppStrings.appName}, ${AppStrings.tagline}. Sedang menyiapkan aplikasi.',
        child: Stack(
          children: <Widget>[
            const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.full)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: WaveMotion(animation: _wave, height: 160),
            ),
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
                              FadeTransition(
                                opacity: logoIn,
                                alwaysIncludeSemantics: true,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.9, end: 1).animate(logoIn),
                                  child: BrandLockup(height: short ? 72 : 96),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              ExcludeSemantics(
                                child: FadeTransition(
                                  opacity: textIn,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.25),
                                      end: Offset.zero,
                                    ).animate(textIn),
                                    child: Column(
                                      children: <Widget>[
                                        const Text(AppStrings.appName, style: AppText.wordmark),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          AppStrings.tagline,
                                          style: AppText.body.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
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
