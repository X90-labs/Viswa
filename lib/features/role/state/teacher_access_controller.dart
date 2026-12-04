import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/time/app_clock.dart';
import '../domain/teacher_access.dart';

enum TeacherAccessStatus { idle, verifying, empty, denied, locked, notConfigured, granted }

class TeacherAccessController extends ChangeNotifier {
  TeacherAccessController({
    required this.verifier,
    required this.clock,
    required this.onGranted,
    this.minCheck = const Duration(milliseconds: 350),
    this.maxAttempts = 5,
    this.baseLockout = const Duration(seconds: 30),
    this.maxLockout = const Duration(minutes: 5),
  }) : assert(maxAttempts > 0);

  final TeacherAccessCodeVerifier verifier;
  final AppClock clock;
  final VoidCallback onGranted;
  final Duration minCheck;
  final int maxAttempts;
  final Duration baseLockout;
  final Duration maxLockout;

  TeacherAccessStatus _status = TeacherAccessStatus.idle;
  int _failures = 0;
  int _lockouts = 0;
  Duration? _lockedUntil;
  bool _disposed = false;

  TeacherAccessStatus get status => _status;

  bool get isVerifying => _status == TeacherAccessStatus.verifying;

  bool get isConfigured => verifier.isConfigured;

  int get attemptsLeft => maxAttempts - _failures;

  Duration get lockRemaining {
    final Duration? until = _lockedUntil;
    if (until == null) return Duration.zero;
    final Duration left = until - clock.now();
    return left.isNegative ? Duration.zero : left;
  }

  bool get isLocked => lockRemaining > Duration.zero;

  void reset() {
    if (_status == TeacherAccessStatus.verifying) return;
    if (_status == TeacherAccessStatus.idle) return;
    _status = TeacherAccessStatus.idle;
    _notify();
  }

  void refreshLock() {
    if (_status == TeacherAccessStatus.locked && !isLocked) {
      _lockedUntil = null;
      _status = TeacherAccessStatus.idle;
      _notify();
    }
  }

  Future<void> submit(String rawCode) async {
    if (_disposed || isVerifying) return;
    if (isLocked) {
      _status = TeacherAccessStatus.locked;
      _notify();
      return;
    }
    if (!verifier.isConfigured) {
      _status = TeacherAccessStatus.notConfigured;
      _notify();
      return;
    }
    final String code = rawCode.trim();
    if (code.isEmpty) {
      _status = TeacherAccessStatus.empty;
      _notify();
      return;
    }
    _status = TeacherAccessStatus.verifying;
    _notify();

    AccessDecision decision;
    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        verifier.verify(code),
        Future<void>.delayed(minCheck).then<Object>((_) => 0),
      ]);
      decision = results.first as AccessDecision;
    } catch (_) {
      decision = AccessDecision.denied;
    }
    if (_disposed) return;

    switch (decision) {
      case AccessDecision.granted:
        _failures = 0;
        _lockouts = 0;
        _lockedUntil = null;
        _status = TeacherAccessStatus.granted;
        _notify();
        onGranted();
      case AccessDecision.notConfigured:
        _status = TeacherAccessStatus.notConfigured;
        _notify();
      case AccessDecision.denied:
        _failures++;
        if (_failures >= maxAttempts) {
          _lockouts++;
          final int factor = math.pow(2, _lockouts - 1).toInt();
          final Duration lock = baseLockout * factor;
          _lockedUntil = clock.now() + (lock > maxLockout ? maxLockout : lock);
          _failures = 0;
          _status = TeacherAccessStatus.locked;
        } else {
          _status = TeacherAccessStatus.denied;
        }
        _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
