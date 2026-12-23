Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

int _toInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

/// One row of GET /api/broadcasts/student.
class StudentBroadcastItem {
  const StudentBroadcastItem({
    required this.id,
    required this.title,
    required this.message,
    required this.programmeName,
    required this.courseName,
    required this.validTill,
    required this.isExpired,
    this.academicSessionName,
    this.facultyName,
    this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  final String programmeName;
  final String courseName;
  final String? academicSessionName;
  final String? facultyName;
  final DateTime validTill;
  final bool isExpired;
  final DateTime? createdAt;

  /// Flag OR date: a broadcast that expires while the screen is open
  /// disappears without waiting for the next API call.
  bool get expired => isExpired || !validTill.isAfter(DateTime.now());

  factory StudentBroadcastItem.fromJson(Map<String, dynamic> json) {
    final j = _map(json);
    return StudentBroadcastItem(
      id: _toInt(j['id']),
      title: j['title']?.toString() ?? '',
      message: j['message']?.toString() ?? '',
      programmeName: j['programmeName']?.toString() ?? '',
      courseName: j['courseName']?.toString() ?? '',
      academicSessionName: j['academicSessionName']?.toString(),
      facultyName: j['facultyName']?.toString(),
      validTill: DateTime.tryParse(j['validTill']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isExpired: j['isExpired'] == true,
      createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? ''),
    );
  }
}