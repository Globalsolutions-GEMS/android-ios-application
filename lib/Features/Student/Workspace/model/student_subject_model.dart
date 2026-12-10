Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

// Remove extra spaces from names
String _clean(dynamic v) =>
    (v?.toString() ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// One subject card in the Student Workspace.
class StudentSubject {
  const StudentSubject({
    required this.id,
    required this.name,
    required this.code,
    required this.courseId,
    required this.courseName,
  });

  final int id; // subjectDefinition.id
  final String name;
  final String code;
  final int courseId;
  final String courseName;

  /// Reads subjects from the final-preferences response.
  /// The same subject can repeat (Major + Minor), so duplicates are removed.
  static List<StudentSubject> fromResponse(dynamic body) {
    final list = _map(body)['otherSubjectCategories'];
    if (list is! List) return const [];

    final byId = <int, StudentSubject>{};
    for (final item in list) {
      final row = _map(item);
      final subject = _map(row['subjectDefinition']);
      final course = _map(row['course']);
      final id = subject['id'];
      if (id is! num) continue;

      byId.putIfAbsent(
        id.toInt(),
        () => StudentSubject(
          id: id.toInt(),
          name: _clean(subject['subjectName']),
          code: _clean(subject['subjectCode']),
          courseId: course['id'] is num ? (course['id'] as num).toInt() : 0,
          courseName: _clean(course['courseName']),
        ),
      );
    }

    final subjects = byId.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return subjects;
  }
}