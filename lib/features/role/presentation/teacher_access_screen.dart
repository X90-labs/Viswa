import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_services.dart';
import '../../../core/audio/sfx.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/organic_background.dart';
import '../../../shared/widgets/semantic_id.dart';
import '../state/teacher_access_controller.dart';

class TeacherAccessScreen extends StatefulWidget {
  const TeacherAccessScreen({super.key});

  @override
  State<TeacherAccessScreen> createState() => _TeacherAccessScreenState();
}

class _TeacherAccessScreenState extends State<TeacherAccessScreen> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _lockTimer;
  bool _obscured = true;
  bool _bound = false;
  late TeacherAccessController _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bound) return;
    _bound = true;
    _controller = AppScope.read(context).teacherAccess;
    _controller.addListener(_onChanged);
    if (_controller.isLocked) _startLockTimer();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _lockTimer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    switch (_controller.status) {
      case TeacherAccessStatus.granted:
        _code.clear();
        Navigator.of(context).maybePop();
      case TeacherAccessStatus.locked:
        _code.clear();
        _startLockTimer();
      case TeacherAccessStatus.denied:
        _code.selection = TextSelection(baseOffset: 0, extentOffset: _code.text.length);
        _focus.requestFocus();
      case TeacherAccessStatus.idle:
      case TeacherAccessStatus.verifying:
      case TeacherAccessStatus.empty:
      case TeacherAccessStatus.notConfigured:
        break;
    }
  }

  void _startLockTimer() {
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _controller.refreshLock();
      if (!_controller.isLocked) timer.cancel();
      setState(() {});
    });
  }

  Future<void> _submit() async {
    final AppServices services = AppScope.read(context);
    unawaited(services.sfx.play(SfxEvent.tap));
    await _controller.submit(_code.text);
  }

  String _lockMessage() {
    final int seconds = (_controller.lockRemaining.inMilliseconds / 1000).ceil();
    return 'Terlalu banyak percobaan salah. Coba lagi dalam $seconds detik.';
  }

  void _onEdited(String _) {
    final TeacherAccessStatus status = _controller.status;
    if (status == TeacherAccessStatus.empty || status == TeacherAccessStatus.denied) {
      _controller.reset();
    }
  }

  String? _message() {
    if (!_controller.isConfigured) return AppStrings.teacherAccessNotConfigured;
    if (_controller.isLocked) return _lockMessage();
    switch (_controller.status) {
      case TeacherAccessStatus.empty:
        return AppStrings.teacherAccessEmpty;
      case TeacherAccessStatus.denied:
        return 'Kode akses salah. Sisa percobaan: ${_controller.attemptsLeft}.';
      case TeacherAccessStatus.locked:
        return _lockMessage();
      case TeacherAccessStatus.notConfigured:
        return AppStrings.teacherAccessNotConfigured;
      case TeacherAccessStatus.idle:
      case TeacherAccessStatus.verifying:
      case TeacherAccessStatus.granted:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? child) {
        final bool verifying = _controller.isVerifying;
        final bool locked = _controller.isLocked;
        final String? message = _message();
        final bool configError =
            !_controller.isConfigured || _controller.status == TeacherAccessStatus.notConfigured;
        return Scaffold(
          appBar: AppBar(
            leading: const SemanticId(Sid.teacherAccessBack, child: BackButton()),
            title: const Text(AppStrings.teacherAccessTitle),
          ),
          body: Stack(
            children: <Widget>[
              const Positioned.fill(child: OrganicBackground(intensity: OrganicIntensity.light)),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      children: <Widget>[
                        const Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(color: AppColors.ice, shape: BoxShape.circle),
                            child: Padding(
                              padding: EdgeInsets.all(AppSpacing.xl),
                              child: Icon(Icons.lock_rounded, size: 40, color: AppColors.deep),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Semantics(
                          header: true,
                          child: const Text(
                            AppStrings.teacherAccessTitle,
                            style: AppText.pageTitle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          AppStrings.teacherAccessIntro,
                          style: AppText.body.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        SemanticId(
                          Sid.teacherAccessCode,
                          child: TextField(
                            controller: _code,
                            focusNode: _focus,
                            obscureText: _obscured,
                            enableSuggestions: false,
                            autocorrect: false,
                            enableIMEPersonalizedLearning: false,
                            enabled: !verifying && !configError,
                            textInputAction: TextInputAction.done,
                            onChanged: _onEdited,
                            onSubmitted: (String _) => _submit(),
                            decoration: InputDecoration(
                              labelText: AppStrings.teacherAccessLabel,
                              prefixIcon: const Icon(Icons.key_rounded),
                              suffixIcon: SemanticId(
                                Sid.teacherToggleCode,
                                child: IconButton(
                                  tooltip: _obscured
                                      ? AppStrings.teacherAccessShow
                                      : AppStrings.teacherAccessHide,
                                  onPressed: () => setState(() => _obscured = !_obscured),
                                  icon: Icon(
                                    _obscured
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (message != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.md),
                          SemanticId(
                            Sid.teacherAccessError,
                            child: Semantics(
                              liveRegion: true,
                              container: true,
                              label: message,
                              excludeSemantics: true,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.errorTint,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: AppColors.error),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.error_rounded,
                                        color: AppColors.error,
                                        size: AppSizes.iconMd,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(child: Text(message, style: AppText.body)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        SemanticId(
                          Sid.teacherSubmitCode,
                          child: FilledButton.icon(
                            onPressed: (verifying || locked || configError) ? null : _submit,
                            icon: verifying
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Icon(Icons.login_rounded),
                            label: Text(
                              verifying
                                  ? AppStrings.teacherAccessChecking
                                  : AppStrings.teacherAccessSubmit,
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const Text(
                          AppStrings.teacherAccessNote,
                          style: AppText.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
