import 'dart:typed_data';

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

num _num(dynamic v) => v is num ? v : 0;

String _fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String _slashDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// ---------- Profile card ----------
class StudentProfile {
  const StudentProfile({
    required this.name,
    required this.rollNumber,
    required this.programme,
    required this.course,
    required this.email,
    this.photo,
  });

  final String name;
  final String rollNumber;
  final String programme;
  final String course;
  final String email;
  final Uint8List? photo;

  factory StudentProfile.fromJson(Map<String, dynamic> json, {Uint8List? photo}) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : <String, dynamic>{};
    final first = student['firstName'] as String? ?? '';
    final last = student['surname'] as String? ?? '';
    return StudentProfile(
      name: '$first $last'.trim(),
      rollNumber: student['rollNumber']?.toString() ?? 'N/A',
      programme: student['programme']?['programmeName'] as String? ?? '',
      course: student['course']?['courseName'] as String? ?? '',
      email: student['email'] as String? ?? '',
      photo: photo,
    );
  }
}

// ---------- Pending fees card ----------
class PendingFees {
  const PendingFees({required this.amount, this.source, this.dueDate});

  final num amount;
  final String? source;
  final String? dueDate;

  factory PendingFees.fromJson(Map<String, dynamic>? json) => PendingFees(
        amount: _num(json?['amount']),
        source: json?['source'] as String?,
        dueDate: json?['dueDate'] as String?,
      );

  bool get hasDue => amount > 0;

  // Same labels as web
  String get statusText {
    if (!hasDue) return 'No Due';
    final date = DateTime.tryParse(dueDate ?? '');
    if (source == 'INSTALLMENTS' && date != null) {
      return 'Due: ${_fmtDate(date)}';
    }
    return 'Due: OverDue';
  }
}

// ---------- Announcements card ----------
class AnnouncementSummary {
  const AnnouncementSummary({required this.count, this.firstTitle});

  final int count;
  final String? firstTitle;
}

// ---------- Standard fees ----------
class DueItem {
  const DueItem({
    required this.title,
    required this.amount,
    required this.dueText,
  });

  final String title;
  final num amount;
  final String dueText;
}

class FeeReceiptItem {
  const FeeReceiptItem({
    required this.number,
    required this.date,
    required this.amount,
    required this.status,
    required this.type,
    required this.course,
    required this.raw,
  });

  final String number;
  final String date;
  final num amount;
  final String status;
  final String type;
  final String course;
  final Map<String, dynamic> raw;

  factory FeeReceiptItem.fromJson(Map<String, dynamic> json) {
    final receipt = json['feeReceipt'] is Map<String, dynamic>
        ? json['feeReceipt'] as Map<String, dynamic>
        : <String, dynamic>{};
    final modes =
        json['paymentModes'] is List ? json['paymentModes'] as List : const [];
    final modeTotal =
        modes.fold<num>(0, (sum, m) => sum + _num(m['paymentAmount']));
    final parsed = DateTime.tryParse(receipt['receiptDate']?.toString() ?? '');
    final code = receipt['receiptType']?.toString();
    final status = receipt['receiptStatus']?.toString() ?? '';
    return FeeReceiptItem(
      number: receipt['receiptNumber']?.toString() ?? '-',
      date: parsed == null ? '-' : _slashDate(parsed),
      amount: receipt['receiptAmount'] is num
          ? receipt['receiptAmount'] as num
          : modeTotal,
      status: status,
      type: code == 'A'
          ? 'First Admission'
          : code == 'C'
              ? 'Counter Payment Receipt'
              : status,
      course: receipt['course']?['courseName']?.toString() ?? '',
      raw: json,
    );
  }
}

class StandardFees {
  const StandardFees({
    required this.totalFee,
    required this.paidAmount,
    required this.pendingAmount,
    required this.sessionName,
    required this.dues,
    required this.payNowAmount,
    required this.receipts,
    this.isInstallment = false,
    this.dueInstallmentIds = const [],
  });

  final num totalFee;
  final num paidAmount;
  final num pendingAmount;
  final String sessionName;
  final List<DueItem> dues;
  final num payNowAmount;
  final List<FeeReceiptItem> receipts;
  final bool isInstallment;
  final List<int> dueInstallmentIds;

  factory StandardFees.fromJson(
    Map<String, dynamic> json,
    List<FeeReceiptItem> receipts,
  ) {
    final fees = json['admissionFees'] is Map<String, dynamic>
        ? json['admissionFees'] as Map<String, dynamic>
        : <String, dynamic>{};
    final installments = fees['courseInstallments'] is List
        ? (fees['courseInstallments'] as List).whereType<Map>().toList()
        : <Map>[];

    final dues = <DueItem>[];
    final dueIds = <int>[];
    num pending = _num(fees['pendingAmount']);
    num payNow = pending;

    if (installments.isNotEmpty) {
      installments.sort((a, b) =>
          _num(a['installmentNo']).compareTo(_num(b['installmentNo'])));
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      pending = 0;
      payNow = 0;
      for (final i in installments) {
        if (i['paid'] == true) continue;
        final amount = _num(i['installmentAmount']) - _num(i['paidAmount']);
        final date = DateTime.tryParse(i['effectiveDate']?.toString() ?? '');
        final overdue = date != null && !date.isAfter(today);
        pending += amount;
        if (overdue) {
          payNow += amount;
          if (i['id'] is num) dueIds.add((i['id'] as num).toInt());
        }
        dues.add(DueItem(
          title: 'Installment ${i['installmentNo'] ?? ''}'.trim(),
          amount: amount,
          dueText: overdue || date == null
              ? 'Due: OverDue'
              : 'Due: ${_fmtDate(date)}',
        ));
      }
    } else {
      final list =
          fees['duePayments'] is List ? fees['duePayments'] as List : const [];
      for (final d in list.whereType<Map>()) {
        dues.add(DueItem(
          title: d['feeHeadName']?.toString() ?? '',
          amount: _num(d['outstandingAmount']),
          dueText: 'Due: OverDue',
        ));
      }
    }

    return StandardFees(
      totalFee: _num(fees['totalFee']),
      paidAmount: _num(fees['paidAmount']),
      pendingAmount: pending,
      sessionName: fees['academicSessionName']?.toString() ?? '',
      dues: dues,
      payNowAmount: payNow,
      receipts: receipts,
      isInstallment: installments.isNotEmpty,
      dueInstallmentIds: dueIds,
    );
  }
}

// ---------- Other fees and certificates ----------
int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

class OtherDueItem {
  const OtherDueItem({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final num amount;
}

class OtherDemand {
  const OtherDemand({
    required this.demandId,
    required this.courseId,
    required this.isCertificate,
    required this.totalAmount,
    required this.totalOutstanding,
    required this.items,
  });

  final int demandId;
  final int courseId;
  final bool isCertificate;
  final num totalAmount;
  final num totalOutstanding;
  final List<OtherDueItem> items;
}

class OtherCourse {
  const OtherCourse({
    required this.courseId,
    required this.courseName,
    required this.demands,
  });

  final int courseId;
  final String courseName;
  final List<OtherDemand> demands;

  bool get hasOutstanding => demands.any((d) => d.totalOutstanding > 0);
}

class _DemandAcc {
  _DemandAcc(this.demandId, this.isCertificate);

  final int demandId;
  final bool isCertificate;
  num totalAmount = 0;
  num totalOutstanding = 0;
  final List<OtherDueItem> items = [];
}

class _CourseAcc {
  _CourseAcc(this.courseId, this.courseName);

  final int courseId;
  String courseName;
  final Map<int, _DemandAcc> demands = {};
}

class OtherFees {
  const OtherFees({
    required this.total,
    required this.paid,
    required this.pending,
    required this.fees,
    required this.certificates,
    required this.receipts,
    this.feeCourses = const [],
    this.certificateCourses = const [],
  });

  final num total;
  final num paid;
  final num pending;
  final List<OtherDueItem> fees;
  final List<OtherDueItem> certificates;
  final List<FeeReceiptItem> receipts;
  final List<OtherCourse> feeCourses;
  final List<OtherCourse> certificateCourses;

  static _DemandAcc _demandOf(
    Map<int, _CourseAcc> courses,
    int courseId,
    String courseName,
    int demandId,
    bool isCertificate,
  ) {
    final course =
        courses.putIfAbsent(courseId, () => _CourseAcc(courseId, courseName));
    if (course.courseName.isEmpty) course.courseName = courseName;
    return course.demands
        .putIfAbsent(demandId, () => _DemandAcc(demandId, isCertificate));
  }

  static List<OtherCourse> _freeze(Map<int, _CourseAcc> courses) =>
      courses.values
          .map((c) => OtherCourse(
                courseId: c.courseId,
                courseName: c.courseName,
                demands: c.demands.values
                    .map((d) => OtherDemand(
                          demandId: d.demandId,
                          courseId: c.courseId,
                          isCertificate: d.isCertificate,
                          totalAmount: d.totalAmount,
                          totalOutstanding: d.totalOutstanding,
                          items: d.items,
                        ))
                    .toList(),
              ))
          .toList();

  factory OtherFees.build({
    required List feeRows,
    required List certificateRows,
    required List<FeeReceiptItem> receipts,
  }) {
    num total = 0;
    num pending = 0;
    final fees = <OtherDueItem>[];
    final certificates = <OtherDueItem>[];
    final feeCourseMap = <int, _CourseAcc>{};
    final certCourseMap = <int, _CourseAcc>{};

    for (final f in feeRows.whereType<Map>()) {
      final amount = _num(f['amount']);
      final outstanding = _num(f['outstandingAmount']);
      final title =
          (f['feeHead']?['headDescription'] ?? f['feeHeadName'] ?? 'Other Fee')
              .toString();
      final courseName = (f['course']?['courseName'] ??
              f['course']?['shortName'] ??
              '')
          .toString();
      total += amount;
      pending += outstanding;

      final demand = _demandOf(
        feeCourseMap,
        _int(f['course']?['id']),
        courseName,
        _int(f['demandId']),
        false,
      );
      demand.totalAmount += amount;
      demand.totalOutstanding += outstanding;

      if (outstanding > 0) {
        final item = OtherDueItem(
          title: title,
          subtitle: courseName,
          amount: outstanding,
        );
        fees.add(item);
        demand.items.add(OtherDueItem(
          title: title,
          subtitle: '',
          amount: outstanding,
        ));
      }
    }

    for (final c in certificateRows.whereType<Map>()) {
      final amount = _num(c['totalAmount']);
      final outstanding = _num(c['outstandingAmount']);
      final name = c['certificateName']?.toString() ?? 'Certificate';
      final courseName = c['courseName']?.toString() ?? '';
      final copies = c['noOfCopies'];
      final reason = c['reason']?.toString() ?? '';
      total += amount;
      pending += outstanding;

      final demand = _demandOf(
        certCourseMap,
        _int(c['courseId']),
        courseName,
        _int(c['studentDemandId'] ?? c['id']),
        true,
      );
      demand.totalAmount += amount;
      demand.totalOutstanding += outstanding;

      if (outstanding > 0) {
        certificates.add(OtherDueItem(
          title: name,
          subtitle: [
            courseName,
            if (copies != null) '$copies copies',
          ].where((s) => s.isNotEmpty).join(' • '),
          amount: outstanding,
        ));
        demand.items.add(OtherDueItem(
          title: 'Certificate - $name',
          subtitle: [
            if (reason.isNotEmpty) 'Reason: $reason',
            if (copies != null) 'Copies: $copies',
          ].join(' • '),
          amount: outstanding,
        ));
      }
    }

    return OtherFees(
      total: total,
      paid: total - pending,
      pending: pending,
      fees: fees,
      certificates: certificates,
      receipts: receipts,
      feeCourses: _freeze(feeCourseMap),
      certificateCourses: _freeze(certCourseMap),
    );
  }
}