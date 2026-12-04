enum UserRole {
  student('student', 'Murid'),
  teacher('teacher', 'Guru');

  const UserRole(this.wire, this.label);

  final String wire;
  final String label;

  bool get isTeacher => this == UserRole.teacher;

  bool get isStudent => this == UserRole.student;
}
