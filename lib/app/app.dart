import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/design/app_theme.dart';
import '../core/strings.dart';
import '../features/onboarding/splash_screen.dart';
import 'app_services.dart';

class ViswaApp extends StatefulWidget {
  const ViswaApp({super.key, this.services, this.home});

  final AppServices? services;
  final Widget? home;

  @override
  State<ViswaApp> createState() => _ViswaAppState();
}

class _ViswaAppState extends State<ViswaApp> with WidgetsBindingObserver {
  late final AppServices _services = widget.services ?? AppServices.production();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _services.sfx.resume();
    } else {
      _services.sfx.suspend();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _services.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: _services,
      child: DefaultAssetBundle(
        bundle: _services.bundle,
        child: MaterialApp(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          locale: const Locale('id'),
          supportedLocales: const <Locale>[Locale('id'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: widget.home ?? const SplashGate(),
        ),
      ),
    );
  }
}
