import '../../Workspace/model/student_subject_model.dart';

/// One table row (one date).
class StudentAttendanceRow {
  StudentAttendanceRow(this.date, this.rollNo);

  final DateTime date;
  final String rollNo;
  final Map<String, String> slots = {}; // slot name -> P / A / NM
}

/// Date-wise table data.
class StudentAttendanceData {
  const StudentAttendanceData({required this.rows, required this.slotNames});

  final List<StudentAttendanceRow> rows;
  final List<String> slotNames;

  factory StudentAttendanceData.fromJson(
    List<dynamic> list, {
    required DateTime from,
    required DateTime to,
    int? projectSessionId,
    int? studentSessionId,
    int? courseId,
  }) {
    final byDate = <DateTime, StudentAttendanceRow>{};
    final slotNames = <String>{};

    for (final record in list) {
      final schedule = record['attendanceSchedule'];
      final student = record['student'];

      final date = DateTime.tryParse(
        schedule?['attendanceDate']?.toString() ?? '',
      );
      if (date == null || date.isBefore(from) || date.isAfter(to)) continue;

      // Same session and course checks as web
      if (projectSessionId != null) {
        final recordSession =
            schedule['subjectTeacher']?['academicSession']?['id'] ??
            student?['academicSession']?['id'] ??
            studentSessionId;
        if (recordSession != projectSessionId ||
            studentSessionId != projectSessionId) {
          continue;
        }
      }
      final recordCourse = student?['course']?['id'];
      if (courseId != null &&
          recordCourse != null &&
          recordCourse != courseId) {
        continue;
      }

      final slot = schedule['attendanceSlot']?['slotName']?.toString();
      if (slot == null) continue;
      slotNames.add(slot);

      final rollNo =
          student?['rollNo'] ??
          student?['rollNumber'] ??
          student?['admissionRollNo'] ??
          '—';
      final row = byDate.putIfAbsent(
        date,
        () => StudentAttendanceRow(date, '$rollNo'),
      );

      final points = record['attendanceStatus']?['points'];
      row.slots[slot] = points == 1 ? 'P' : (points == 0 ? 'A' : 'NM');
    }

    // Slots by number, rows by date
    int number(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

    return StudentAttendanceData(
      slotNames:
          slotNames.toList()..sort((a, b) => number(a).compareTo(number(b))),
      rows: byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date)),
    );
  }
}

/// Attendance summary of one subject.
class SubjectAttendance {
  const SubjectAttendance({
    required this.subject,
    required this.records,
    required this.present,
    required this.absent,
  });

  final StudentSubject subject;
  final List<dynamic> records; // used by the detail screen
  final int present;
  final int absent;

  int get total => present + absent;
  double get ratio => total == 0 ? 0 : present / total;

  factory SubjectAttendance.fromRecords(
    StudentSubject subject,
    List<dynamic> allRecords, {
    int? projectSessionId,
    int? studentSessionId,
    int? courseId,
  }) {
    final records =
        allRecords
            .where(
              (r) =>
                  r['attendanceSchedule']?['subjectTeacher']?['subject']?['id'] ==
                  subject.id,
            )
            .toList();

    // Reuse the table logic so counts always match the list
    final data = StudentAttendanceData.fromJson(
      records,
      from: DateTime(2000),
      to: DateTime(2100),
      projectSessionId: projectSessionId,
      studentSessionId: studentSessionId,
      courseId: courseId,
    );
    final statuses = data.rows.expand((row) => row.slots.values);

    return SubjectAttendance(
      subject: subject,
      records: records,
      present: statuses.where((s) => s == 'P').length,
      absent: statuses.where((s) => s == 'A').length,
    );
  }
}
