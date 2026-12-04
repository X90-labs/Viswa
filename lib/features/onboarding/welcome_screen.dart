import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../core/audio/sfx.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_text.dart';
import '../../core/layout/window_class.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_route.dart';
import '../../shared/widgets/brand_logos.dart';
import '../../shared/widgets/organic_background.dart';
import '../../shared/widgets/semantic_id.dart';
import '../../shared/widgets/sound_toggle.dart';
import '../role/domain/user_role.dart';
import '../role/presentation/teacher_access_screen.dart';
import 'role_illustration.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _selectStudent() {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.roleSelect));
    services.roleSession.enterStudent();
  }

  void _selectTeacher() {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.roleSelect));
    services.teacherAccess.reset();
    Navigator.of(
      context,
    ).push(appRoute<void>((BuildContext context) => const TeacherAccessScreen()));
  }

  Animation<double> _stagger(double begin, double end) => CurvedAnimation(
    parent: _entrance,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  Widget _reveal(Animation<double> animation, Widget child) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(animation),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    Widget teacher(bool horizontal) => _RoleCard(
      role: UserRole.teacher,
      identifier: Sid.welcomeTeacher,
      title: AppStrings.teacherCardTitle,
      body: AppStrings.teacherCardBody,
      action: AppStrings.teacherCardAction,
      onSelect: _selectTeacher,
      horizontal: horizontal,
    );
    Widget student(bool horizontal) => _RoleCard(
      role: UserRole.student,
      identifier: Sid.welcomeStudent,
      title: AppStrings.studentCardTitle,
      body: AppStrings.studentCardBody,
      action: AppStrings.studentCardAction,
      onSelect: _selectStudent,
      horizontal: horizontal,
    );
    return Scaffold(
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.light)),
          SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide = constraints.maxWidth >= AppBreakpoints.medium;
                final double contentWidth = constraints.maxWidth > 960 ? 960 : constraints.maxWidth;
                final double cardWidth = wide
                    ? (contentWidth - AppSpacing.lg * 2 - AppSpacing.lg) / 2
                    : contentWidth - AppSpacing.lg * 2;
                final bool horizontal = cardWidth < 460;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              const Row(
                                children: <Widget>[
                                  Flexible(child: BrandLockup()),
                                  SizedBox(width: AppSpacing.sm),
                                  SoundToggle(),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              _reveal(
                                _stagger(0.0, 0.5),
                                Column(
                                  children: <Widget>[
                                    SemanticId(
                                      Sid.welcomeTitle,
                                      child: Semantics(
                                        header: true,
                                        child: const Text(
                                          AppStrings.welcomeTitle,
                                          style: AppText.display,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      AppStrings.welcomeBody,
                                      style: AppText.bodyLarge.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              if (wide)
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      Expanded(
                                        child: _reveal(_stagger(0.25, 0.75), teacher(horizontal)),
                                      ),
                                      const SizedBox(width: AppSpacing.lg),
                                      Expanded(
                                        child: _reveal(_stagger(0.4, 0.9), student(horizontal)),
                                      ),
                                    ],
                                  ),
                                )
                              else ...<Widget>[
                                _reveal(_stagger(0.25, 0.75), teacher(horizontal)),
                                const SizedBox(height: AppSpacing.lg),
                                _reveal(_stagger(0.4, 0.9), student(horizontal)),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                            ],
                          ),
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
    );
  }
}

class _RoleCard extends StatefulWidget {
  const _RoleCard({
    required this.role,
    required this.identifier,
    required this.title,
    required this.body,
    required this.action,
    required this.onSelect,
    required this.horizontal,
  });

  final bool horizontal;
  final UserRole role;
  final String identifier;
  final String title;
  final String body;
  final String action;
  final VoidCallback onSelect;

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduced = context.reducedMotion;
    return Listener(
      onPointerDown: (PointerDownEvent _) => _set(true),
      onPointerUp: (PointerUpEvent _) => _set(false),
      onPointerCancel: (PointerCancelEvent _) => _set(false),
      child: AnimatedScale(
        scale: _pressed && !reduced ? 0.98 : 1,
        duration: AppMotion.resolve(AppMotion.fast, reducedMotion: reduced),
        child: AppCard(
          hero: true,
          identifier: widget.identifier,
          padding: const EdgeInsets.all(AppSpacing.lg),
          onTap: widget.onSelect,
          semanticLabel: '${widget.title}. ${widget.body}. ${widget.action}.',
          child: Builder(
            builder: (BuildContext context) {
              final bool horizontal = widget.horizontal;
              final Widget action = ExcludeSemantics(
                child: SizedBox(
                  width: horizontal ? double.infinity : null,
                  child: FilledButton.icon(
                    onPressed: widget.onSelect,
                    icon: Icon(
                      widget.role == UserRole.teacher
                          ? Icons.lock_open_rounded
                          : Icons.arrow_forward_rounded,
                    ),
                    label: Text(widget.action),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, AppSizes.buttonHeightLarge),
                    ),
                  ),
                ),
              );
              if (horizontal) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        RoleIllustration(role: widget.role, size: 80),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(widget.title, style: AppText.sectionTitle),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                widget.body,
                                style: AppText.body.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    action,
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  RoleIllustration(role: widget.role),
                  const SizedBox(height: AppSpacing.lg),
                  Text(widget.title, style: AppText.sectionTitle, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    widget.body,
                    style: AppText.body.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  action,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
