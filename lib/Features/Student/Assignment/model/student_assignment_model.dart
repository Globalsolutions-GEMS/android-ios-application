/// Assignment row from GET /api/elearning-assignments/{subjectId}.
class StudentAssignment {
  const StudentAssignment({
    required this.assignmentId,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.marks,
    required this.dueDate,
    required this.submission,
    required this.studentIds,
    required this.allotmentId,
    required this.academicSessionId,
    required this.attachmentName,
  });

  final int assignmentId;
  final int subjectId;
  final String title;
  final String description;
  final double marks;
  final DateTime? dueDate;
  final String submission; // "online" or "offline"
  final List<int> studentIds;
  final int allotmentId;
  final int? academicSessionId;
  final String? attachmentName;

  bool get isOnline => submission == 'online';
  bool get isExpired {
    if (dueDate == null) return false;
    final due = dueDate!.toLocal();
    // Valid till end of the due date
    final end = DateTime(due.year, due.month, due.day + 1);
    return !DateTime.now().isBefore(end);
  }

  factory StudentAssignment.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    final ids = json['studentIds'];
    final session = json['academicSessionId'];
    final file = json['attachmentName']?.toString();

    return StudentAssignment(
      assignmentId: toInt(json['assignmentId']),
      subjectId: toInt(json['subjectId']),
      title: json['assignmentTitle']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      marks: (json['assignmentMarks'] as num?)?.toDouble() ?? 0,
      dueDate: DateTime.tryParse(json['dateOfSubmission']?.toString() ?? ''),
      submission: (json['submission']?.toString() ?? '').toLowerCase(),
      studentIds: ids is List ? ids.map(toInt).toList() : <int>[],
      allotmentId: toInt(json['subjectTeacherAllotmentId']),
      academicSessionId: session == null ? null : toInt(session),
      attachmentName: (file == null || file.isEmpty) ? null : file,
    );
  }
}
