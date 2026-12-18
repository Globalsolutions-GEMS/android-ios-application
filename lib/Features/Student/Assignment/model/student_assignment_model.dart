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
    var end = dueDate!.toLocal();
    // No time given: valid till end of that day
    if (end.hour == 0 && end.minute == 0) {
      end = DateTime(end.year, end.month, end.day + 1);
    }
    return DateTime.now().isAfter(end);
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
