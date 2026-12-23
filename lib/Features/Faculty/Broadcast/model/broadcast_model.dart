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

/// One broadcast (faculty list and student list use the same shape).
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

  /// Flag OR date: stays correct even before the backend job runs.
  bool get expired => isExpired || !validTill.isAfter(DateTime.now());

  factory BroadcastItem.fromJson(Map<String, dynamic> json) {
    final json0 = _map(json);
    return BroadcastItem(
      id: _toInt(json0['id']),
      title: json0['title']?.toString() ?? '',
      message: json0['message']?.toString() ?? '',
      programmeName: json0['programmeName']?.toString() ?? '',
      courseName: json0['courseName']?.toString() ?? '',
      academicSessionName: json0['academicSessionName']?.toString(),
      facultyName: json0['facultyName']?.toString(),
      validFrom: DateTime.tryParse(json0['validFrom']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      validTill: DateTime.tryParse(json0['validTill']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isExpired: json0['isExpired'] == true,
      expiredAt: DateTime.tryParse(json0['expiredAt']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json0['createdAt']?.toString() ?? ''),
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