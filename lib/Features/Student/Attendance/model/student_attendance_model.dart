// Helpers
Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
int _int(dynamic v) => v is num ? v.toInt() : 0;

/// One attendance entry (one lecture).
class StudentAttendanceRecord {
  const StudentAttendanceRecord({
    required this.date,
    required this.subjectName,
    required this.subjectCode,
    required this.lectureType,
    required this.slotName,
    required this.statusName,
    required this.total,
    required this.present,
  });

  final DateTime? date;
  final String subjectName;
  final String subjectCode;
  final String lectureType;
  final String slotName;
  final String statusName;
  final int total; // lectures counted
  final int present; // lectures attended

  bool get isPresent => present > 0;

  factory StudentAttendanceRecord.fromJson(Map<String, dynamic> json) {
    final schedule = _map(json['attendanceSchedule']);
    final subject = _map(_map(schedule['subjectTeacher'])['subject']);
    final slot = _map(schedule['attendanceSlot']);
    final status = _map(json['attendanceStatus']);

    final totalLecture = _int(json['totalLecture']);
    final presentCount = json['presentCount'];

    return StudentAttendanceRecord(
      date: DateTime.tryParse(schedule['attendanceDate']?.toString() ?? ''),
      subjectName: subject['subjectName']?.toString() ?? '-',
      subjectCode: subject['subjectCode']?.toString() ?? '',
      lectureType: schedule['lectureType']?.toString() ?? '',
      slotName: slot['slotName']?.toString() ?? '',
      statusName: status['statusName']?.toString() ?? '',
      total: totalLecture > 0 ? totalLecture : 1,
      // Same as web: presentCount, else status points
      present: presentCount is num
          ? presentCount.toInt()
          : _int(status['points']),
    );
  }
}

/// Attendance total for one subject.
class StudentSubjectAttendance {
  const StudentSubjectAttendance({
    required this.subjectName,
    required this.subjectCode,
    required this.total,
    required this.present,
  });

  final String subjectName;
  final String subjectCode;
  final int total;
  final int present;

  double get percentage => total == 0 ? 0 : present * 100 / total;
}

/// Full attendance data: records + subject-wise totals.
class StudentAttendanceData {
  const StudentAttendanceData({required this.records, required this.subjects});

  final List<StudentAttendanceRecord> records;
  final List<StudentSubjectAttendance> subjects;

  int get total => records.fold(0, (sum, r) => sum + r.total);
  int get present => records.fold(0, (sum, r) => sum + r.present);
  double get percentage => total == 0 ? 0 : present * 100 / total;

  factory StudentAttendanceData.fromJson(List<dynamic> list) {
    final records = list
        .whereType<Map>()
        .map((e) => StudentAttendanceRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    // Latest first
    records.sort(
      (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)),
    );

    final totals = <String, List<int>>{}; // subject -> [total, present]
    final codes = <String, String>{};
    for (final r in records) {
      final t = totals.putIfAbsent(r.subjectName, () => [0, 0]);
      t[0] += r.total;
      t[1] += r.present;
      codes[r.subjectName] = r.subjectCode;
    }

    final subjects = [
      for (final e in totals.entries)
        StudentSubjectAttendance(
          subjectName: e.key,
          subjectCode: codes[e.key] ?? '',
          total: e.value[0],
          present: e.value[1],
        ),
    ];

    return StudentAttendanceData(records: records, subjects: subjects);
  }
}