class DataIssue {
  const DataIssue(this.location, this.message);

  final String location;
  final String message;

  @override
  String toString() => '$location: $message';

  @override
  bool operator ==(Object other) =>
      other is DataIssue && other.location == location && other.message == message;

  @override
  int get hashCode => Object.hash(location, message);
}

class DataValidationException implements Exception {
  const DataValidationException(this.source, this.issues);

  final String source;
  final List<DataIssue> issues;

  String get summary => issues.isEmpty
      ? 'Data pada $source tidak valid.'
      : '${issues.length} masalah ditemukan pada $source.';

  String get detail =>
      <String>[source, for (final DataIssue issue in issues) '• $issue'].join('\n');

  @override
  String toString() => detail;
}

typedef AssetExists = bool Function(String path);

class IssueCollector {
  IssueCollector(this.source);

  final String source;
  final List<DataIssue> issues = <DataIssue>[];

  void add(String location, String message) => issues.add(DataIssue(location, message));

  Never fail() => throw DataValidationException(source, List<DataIssue>.unmodifiable(issues));

  void throwIfAny() {
    if (issues.isNotEmpty) fail();
  }

  String? requireString(Map<String, Object?> map, String key, String location) {
    final Object? value = map[key];
    if (value is! String || value.trim().isEmpty) {
      add('$location.$key', 'wajib berupa teks yang tidak kosong');
      return null;
    }
    return value;
  }
}
