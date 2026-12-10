Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

int _toInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

/// One row of GET /api/announcements/student.
class StudentAnnouncement {
  const StudentAnnouncement({
    required this.id,
    required this.title,
    required this.content,
    required this.validUntil,
    required this.subjectId,
    required this.courseId,
    required this.studentIds,
    this.scheduleAt,
    this.academicSessionId,
    this.attachmentName,
  });

  final int id;
  final String title;
  final String content;
  final DateTime validUntil;
  final int subjectId;
  final int courseId;
  final List<int> studentIds;
  final DateTime? scheduleAt;
  final int? academicSessionId;
  final String? attachmentName;

  bool get hasAttachment => attachmentName?.trim().isNotEmpty ?? false;

  factory StudentAnnouncement.fromJson(Map<String, dynamic> json) {
    final allotment = _map(json['subjectTeacherAllotment']);
    final session = json['academicSession'];
    final students = json['studentIds'];

    return StudentAnnouncement(
      id: _toInt(json['announcementId'] ?? json['id']),
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      validUntil: DateTime.tryParse(json['validUntil']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      scheduleAt: DateTime.tryParse(json['scheduleAt']?.toString() ?? ''),
      subjectId: _toInt(_map(allotment['subject'])['id']),
      courseId: _toInt(_map(allotment['course'])['id']),
      academicSessionId: session == null
          ? null
          : _toInt(session is Map ? session['id'] : session),
      studentIds: students is List ? students.map(_toInt).toList() : const [],
      attachmentName: json['attachmentName']?.toString(),
    );
  }
}

/// dd/MM/yyyy
String formatAnnouncementDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// dd/MM/yyyy, 3:30 PM
String formatAnnouncementDateTime(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '${formatAnnouncementDate(d)}, $hour:$minute $period';
}
