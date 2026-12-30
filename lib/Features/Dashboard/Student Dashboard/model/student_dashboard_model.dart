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
  });

  final num totalFee;
  final num paidAmount;
  final num pendingAmount;
  final String sessionName;
  final List<DueItem> dues;
  final num payNowAmount;
  final List<FeeReceiptItem> receipts;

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
    num pending = _num(fees['pendingAmount']);
    num payNow = pending;

    if (installments.isNotEmpty) {
      // Installment mode (same as web)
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
        if (overdue) payNow += amount;
        dues.add(DueItem(
          title: 'Installment ${i['installmentNo'] ?? ''}'.trim(),
          amount: amount,
          dueText: overdue || date == null
              ? 'Due: OverDue'
              : 'Due: ${_fmtDate(date)}',
        ));
      }
    } else {
      // Fee head mode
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
    );
  }
}

// ---------- Other fees and certificates ----------
class OtherDueItem {
  const OtherDueItem({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final num amount; // outstanding
}

class OtherFees {
  const OtherFees({
    required this.total,
    required this.paid,
    required this.pending,
    required this.fees,
    required this.certificates,
    required this.receipts,
  });

  final num total;
  final num paid;
  final num pending;
  final List<OtherDueItem> fees;
  final List<OtherDueItem> certificates;
  final List<FeeReceiptItem> receipts;

  factory OtherFees.build({
    required List feeRows,
    required List certificateRows,
    required List<FeeReceiptItem> receipts,
  }) {
    num total = 0;
    num pending = 0;
    final fees = <OtherDueItem>[];
    final certificates = <OtherDueItem>[];

    for (final f in feeRows.whereType<Map>()) {
      final amount = _num(f['amount']);
      final outstanding = _num(f['outstandingAmount']);
      total += amount;
      pending += outstanding;
      if (outstanding > 0) {
        fees.add(OtherDueItem(
          title: (f['feeHeadName'] ?? f['feeHead']?['headDescription'] ?? 'Fee')
              .toString(),
          subtitle: f['course']?['courseName']?.toString() ?? '',
          amount: outstanding,
        ));
      }
    }

    for (final c in certificateRows.whereType<Map>()) {
      final amount = _num(c['totalAmount']);
      final outstanding = _num(c['outstandingAmount']);
      total += amount;
      pending += outstanding;
      if (outstanding > 0) {
        final copies = c['noOfCopies'];
        certificates.add(OtherDueItem(
          title: c['certificateName']?.toString() ?? 'Certificate',
          subtitle: [
            c['courseName']?.toString() ?? '',
            if (copies != null) '$copies copies',
          ].where((s) => s.isNotEmpty).join(' • '),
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
    );
  }
}