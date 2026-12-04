import 'dart:convert';

enum AccessDecision { granted, denied, notConfigured }

abstract interface class TeacherAccessCodeVerifier {
  bool get isConfigured;

  Future<AccessDecision> verify(String code);
}

class ConfiguredCodeVerifier implements TeacherAccessCodeVerifier {
  ConfiguredCodeVerifier(String? code)
    : _expected = (code == null || code.trim().isEmpty) ? null : utf8.encode(code.trim());

  factory ConfiguredCodeVerifier.fromEnvironment() =>
      ConfiguredCodeVerifier(const String.fromEnvironment('VISWA_TEACHER_ACCESS_CODE'));

  final List<int>? _expected;

  @override
  bool get isConfigured => _expected != null;

  @override
  Future<AccessDecision> verify(String code) async {
    final List<int>? expected = _expected;
    if (expected == null) return AccessDecision.notConfigured;
    final List<int> given = utf8.encode(code.trim());
    int difference = given.length ^ expected.length;
    final int longest = given.length > expected.length ? given.length : expected.length;
    for (int i = 0; i < longest; i++) {
      final int a = i < given.length ? given[i] : 0;
      final int b = i < expected.length ? expected[i] : 0;
      difference |= a ^ b;
    }
    return difference == 0 ? AccessDecision.granted : AccessDecision.denied;
  }
}
