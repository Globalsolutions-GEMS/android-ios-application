/// One row of the student's read-only teaching plan.
class StudentTeachingPlan {
  const StudentTeachingPlan({
    required this.unitName,
    required this.topicName,
    required this.plannedDate,
  });

  final String unitName;
  final String topicName;
  final DateTime? plannedDate;

  /// The endpoint is already scoped by student + subject + date range.
  /// NOTE: `academicSession` in this response is a session number, not the
  /// academicSession entity id stored in prefs — filtering on it drops all
  /// rows, so only courseId is checked here.
  /// Then sorted by plannedDate ascending.
  static List<StudentTeachingPlan> fromResponse(
    dynamic body, {
    required int courseId,
    int? academicSessionId,
  }) {
    if (body is! List) return const [];

    final rows = <StudentTeachingPlan>[];
    for (final item in body) {
      if (item is! Map) continue;
      final json = Map<String, dynamic>.from(item);

      final planCourse = json['courseId'];
      if (planCourse is! num || planCourse.toInt() != courseId) continue;

      rows.add(StudentTeachingPlan(
        unitName: json['unitName']?.toString().trim() ?? '',
        topicName: json['topicName']?.toString().trim() ?? '',
        plannedDate: DateTime.tryParse(json['plannedDate']?.toString() ?? ''),
      ));
    }

    rows.sort((a, b) {
      if (a.plannedDate == null && b.plannedDate == null) return 0;
      if (a.plannedDate == null) return 1;
      if (b.plannedDate == null) return -1;
      return a.plannedDate!.compareTo(b.plannedDate!);
    });
    return rows;
  }
}