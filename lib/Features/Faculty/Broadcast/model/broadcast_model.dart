Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

int _toInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

int? _toIntOrNull(dynamic v) =>
    v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));

/// One row of GET /api/broadcasts/faculty/courses (dropdown option).
class BroadcastCourse {
  const BroadcastCourse({
    required this.courseId,
    required this.courseName,
    required this.programmeId,
    required this.programmeName,
    this.academicSessionId,
    this.academicSessionName,
  });

  final int courseId;
  final String courseName;
  final int programmeId;
  final String programmeName;
  final int? academicSessionId;
  final String? academicSessionName;

  String get label {
    final session = academicSessionName?.trim() ?? '';
    return session.isEmpty ? courseName : '$courseName  •  $session';
  }

  factory BroadcastCourse.fromJson(Map<String, dynamic> json) {
    return BroadcastCourse(
      courseId: _toInt(json['courseId']),
      courseName: json['courseName']?.toString() ?? '',
      programmeId: _toInt(json['programmeId']),
      programmeName: json['programmeName']?.toString() ?? '',
      academicSessionId: _toIntOrNull(json['academicSessionId']),
      academicSessionName: json['academicSessionName']?.toString(),
    );
  }
}

/// One broadcast of the faculty list.
class BroadcastItem {
  const BroadcastItem({
    required this.id,
    required this.title,
    required this.message,
    required this.programmeName,
    required this.courseName,
    required this.validFrom,
    required this.validTill,
    required this.isExpired,
    this.academicSessionName,
    this.facultyName,
    this.expiredAt,
    this.createdAt,
    this.hasAttachment = false,
    this.attachmentName,
    this.attachmentType,
    this.attachmentSize,
  });

  final int id;
  final String title;
  final String message;
  final String programmeName;
  final String courseName;
  final String? academicSessionName;
  final String? facultyName;
  final DateTime validFrom;
  final DateTime validTill;
  final bool isExpired;
  final DateTime? expiredAt;
  final DateTime? createdAt;
  final bool hasAttachment;
  final String? attachmentName;
  final String? attachmentType;
  final int? attachmentSize;

  /// Flag OR date: stays correct even before the backend job runs.
  bool get expired => isExpired || !validTill.isAfter(DateTime.now());

  factory BroadcastItem.fromJson(Map<String, dynamic> json) {
    final j = _map(json);
    return BroadcastItem(
      id: _toInt(j['id']),
      title: j['title']?.toString() ?? '',
      message: j['message']?.toString() ?? '',
      programmeName: j['programmeName']?.toString() ?? '',
      courseName: j['courseName']?.toString() ?? '',
      academicSessionName: j['academicSessionName']?.toString(),
      facultyName: j['facultyName']?.toString(),
      validFrom: DateTime.tryParse(j['validFrom']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      validTill: DateTime.tryParse(j['validTill']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isExpired: j['isExpired'] == true,
      expiredAt: DateTime.tryParse(j['expiredAt']?.toString() ?? ''),
      createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? ''),
      hasAttachment: j['hasAttachment'] == true,
      attachmentName: j['attachmentName']?.toString(),
      attachmentType: j['attachmentType']?.toString(),
      attachmentSize: _toIntOrNull(j['attachmentSize']),
    );
  }
}

/// dd/MM/yyyy
String formatBroadcastDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// dd/MM/yyyy, 3:30 PM
String formatBroadcastDateTime(DateTime d) {
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '${formatBroadcastDate(d)}, $hour:$minute $period';
}

/// Backend LocalDateTime format (IST wall-clock, no timezone suffix).
String toBroadcastApiDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}'
      'T${two(d.hour)}:${two(d.minute)}:00';
}