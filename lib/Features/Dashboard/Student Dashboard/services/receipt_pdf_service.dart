import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';
import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

// Builds the fee receipt PDF with the same logic as the web and opens it
class ReceiptPdfService {
  ReceiptPdfService._();

  static const _units = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
  ];
  static const _teens = [
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];
  static const _tens = [
    '', 'Ten', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy',
    'Eighty', 'Ninety',
  ];

  // Web numberToWords, ported as it is
  static String _lessThanThousand(int n) {
    if (n == 0) return '';
    if (n < 10) return _units[n];
    if (n < 20) return _teens[n - 10];
    if (n < 100) {
      return _tens[n ~/ 10] + (n % 10 != 0 ? ' ${_units[n % 10]}' : '');
    }
    return '${_units[n ~/ 100]} Hundred' +
        (n % 100 != 0 ? ' and ${_lessThanThousand(n % 100)}' : '');
  }

  static String _convert(int n) {
    if (n == 0) return '';
    if (n >= 10000000) {
      return '${_convert(n ~/ 10000000)} Crore' +
          (n % 10000000 != 0 ? ' ${_convert(n % 10000000)}' : '');
    }
    if (n >= 100000) {
      return '${_convert(n ~/ 100000)} Lakh' +
          (n % 100000 != 0 ? ' ${_convert(n % 100000)}' : '');
    }
    if (n >= 1000) {
      return '${_lessThanThousand(n ~/ 1000)} Thousand' +
          (n % 1000 != 0 ? ' ${_lessThanThousand(n % 1000)}' : '');
    }
    return _lessThanThousand(n);
  }

  static String _words(num value) {
    if (value == 0) return 'Zero Rupees Only';
    final rupees = value.floor();
    final paise = ((value - rupees) * 100).round();
    var result = _convert(rupees).trim();
    result = result.isNotEmpty ? '$result Rupees' : '';
    if (paise > 0) {
      result = result.isNotEmpty ? '$result and ' : '';
      result += '${_lessThanThousand(paise)} Paise';
    }
    return '${result.isEmpty ? 'Zero' : result} Only';
  }

  // Print values as they are, without currency or decimals (like web)
  static String _plain(dynamic v) {
    if (v == null) return '';
    if (v is num && v == v.truncate()) return v.truncate().toString();
    return v.toString();
  }

  // Same as JS: empty value falls back
  static String _or(dynamic v, String fallback) {
    final s = v?.toString() ?? '';
    return s.isEmpty ? fallback : s;
  }

  static List<Map> _list(dynamic v) =>
      v is List ? v.whereType<Map>().toList() : <Map>[];

  static String _printDate() {
    final n = DateTime.now();
    String p(int v) => v.toString().padLeft(2, '0');
    final hour = n.hour % 12 == 0 ? 12 : n.hour % 12;
    final period = n.hour >= 12 ? 'PM' : 'AM';
    return '${p(n.day)}/${p(n.month)}/${n.year} | '
        '$hour:${p(n.minute)}:${p(n.second)} $period';
  }

  // Institute details come from the profile API, same as web
  static Future<Map<String, dynamic>> _institute(
    SharedPreferences prefs,
  ) async {
    try {
      final response = await ApiClient().getData(ApiEndPoints.getProfile);
      final body = response.body;
      if (ApiChecker.checkApi(response) == null && body is Map) {
        final inst = body['ourUsers']?['institute'];
        if (inst is Map) return Map<String, dynamic>.from(inst);
      }
    } catch (_) {}
    return {
      'instituteName': prefs.getString('institute_name'),
      'instituteAddress': prefs.getString('institute_address'),
    };
  }

  static pw.Widget _line(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 90,
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
            ),
          ],
        ),
      );

  static pw.Widget _head(String text) => pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
      );

  static pw.Widget _cell(String text) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(fontSize: 8),
        ),
      );

  /// Creates the receipt PDF and opens it.
  /// Throws an Exception with a readable message on failure.
  static Future<void> generateAndOpen(FeeReceiptItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getInt('student_id')?.toString() ?? '';
    final userName = prefs.getString('user_name') ?? '';
    final institute = await _institute(prefs);

    final raw = item.raw;
    final receipt = raw['feeReceipt'] is Map
        ? Map<String, dynamic>.from(raw['feeReceipt'] as Map)
        : <String, dynamic>{};
    final modes = _list(raw['paymentModes']);
    final heads = _list(raw['feeHeads']);
    final total = receipt['receiptAmount'] is num
        ? receipt['receiptAmount'] as num
        : 0;

    // Fee heads: even index left, odd index right
    final left = <List<String>>[];
    final right = <List<String>>[];
    for (var i = 0; i < heads.length; i++) {
      final h = heads[i];
      final description = _or(
        h['feeHead']?['headDescription'],
        _or(h['feeHead']?['shortName'], ''),
      );
      final paid = h['amountPaid'];
      final amount = (paid == null || paid == 0 || paid == '')
          ? '0'
          : _plain(paid);
      (i % 2 == 0 ? left : right).add([description, amount]);
    }
    while (left.length > right.length) {
      right.add(['', '']);
    }
    while (right.length > left.length) {
      left.add(['', '']);
    }

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(10, 20, 10, 30),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Print Date: ${_printDate()} | User: $userName',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} / ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ],
        ),
        build: (ctx) => [
          pw.Center(
            child: pw.Text(
              _or(institute['societyName'], 'Educational Society'),
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              _or(institute['instituteName'], 'Institute Name'),
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              _or(institute['instituteAddress'], 'Institute Address'),
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
          pw.Divider(),
          pw.Center(
            child: pw.Text(
              'Fees Receipt',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          _line('Student ID', studentId),
          _line('Student Name', _plain(receipt['studentName'])),
          _line('Course', _or(receipt['course']?['courseName'], item.course)),
          _line('Receipt No.', _plain(receipt['receiptNumber'])),
          _line('Receipt Date', _plain(receipt['receiptDate'])),
          _line('Total', _plain(total)),
          pw.SizedBox(height: 4),
          // Payment modes, right aligned
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                for (final m in modes)
                  if (m['paymentMode'] == 'Cash')
                    pw.Text(
                      'Net Payable: ${_plain(m['paymentAmount'])}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    )
                  else
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 4),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            '${_plain(m['paymentMode'])}: '
                            '${_plain(m['paymentAmount'])}',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          if (_plain(m['transactionId']).isNotEmpty)
                            pw.Text(
                              'Transaction ID: ${_plain(m['transactionId'])}',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          if (m['bank'] is Map)
                            pw.Text(
                              'Bank: ${_plain(m['bank']['bankName'])}',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          // Two side by side tables, same as web
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.black, width: 0.75),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.5),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.5),
              3: pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF8697C4),
                ),
                children: [
                  _head('PARTICULARS'),
                  _head('AMOUNT'),
                  _head('PARTICULARS'),
                  _head('AMOUNT'),
                ],
              ),
              for (var i = 0; i < left.length; i++)
                pw.TableRow(
                  children: [
                    _cell(left[i][0]),
                    _cell(left[i][1]),
                    _cell(right[i][0]),
                    _cell(right[i][1]),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 8),
          _line('In Words', _words(total)),
          _line('TOTAL', _plain(total)),
          _line('Received By', ''),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Principal: ${_or(institute['principalName'], 'N/A')}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'N.B.:',
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            '- Cheque acknowledged subject to realization.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(
            '- This receipt should be carefully preserved and must be '
            'produced when claiming a refund of Fee/Deposit.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(
            '- Payment will be made to this student only or to a person '
            'authorized by him/her in writing to receive the payment, on '
            'production of the student identity card.',
            style: const pw.TextStyle(fontSize: 8),
          ),
          pw.Text(
            '- Please note that reserved category students need to fill up '
            'the required scholarship/freeship form so that the Govt. of '
            'Maharashtra can process their application.',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final safeName = item.number.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File('${dir.path}/$safeName.pdf');
    await file.writeAsBytes(await doc.save(), flush: true);

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception(
        result.message.isNotEmpty
            ? result.message
            : 'No app found to open this file.',
      );
    }
  }
}