import 'package:flutter/material.dart';

import '../core/design/app_spacing.dart';
import '../core/layout/window_class.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/role/state/role_session.dart';
import 'app_services.dart';
import 'shell/app_shell.dart';

class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) {
    final RoleSession session = AppScope.of(context).roleSession;
    return ListenableBuilder(
      listenable: session,
      builder: (BuildContext context, Widget? child) {
        final Widget content = session.hasRole
            ? KeyedSubtree(
                key: ValueKey<String>('shell-${session.role!.wire}'),
                child: const AppShell(),
              )
            : const KeyedSubtree(key: ValueKey<String>('welcome'), child: WelcomeScreen());
        return AnimatedSwitcher(
          duration: AppMotion.resolve(AppMotion.page, reducedMotion: context.reducedMotion),
          child: content,
        );
      },
    );
  }
}
