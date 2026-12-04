import 'package:flutter/foundation.dart';

import '../domain/user_role.dart';

class RoleSession extends ChangeNotifier {
  RoleSession({this.onRoleCleared});

  final VoidCallback? onRoleCleared;
  UserRole? _role;

  UserRole? get role => _role;

  bool get hasRole => _role != null;

  bool get isTeacher => _role == UserRole.teacher;

  bool get isStudent => _role == UserRole.student;

  void enterStudent() => _set(UserRole.student);

  void enterTeacher() => _set(UserRole.teacher);

  void leave() {
    if (_role == null) return;
    _role = null;
    onRoleCleared?.call();
    notifyListeners();
  }

  void _set(UserRole role) {
    if (_role == role) return;
    final bool changing = _role != null;
    _role = role;
    if (changing) onRoleCleared?.call();
    notifyListeners();
  }
}
