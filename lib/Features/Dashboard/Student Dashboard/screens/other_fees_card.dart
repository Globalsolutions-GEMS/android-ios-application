import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';
import 'package:erp_app/Core/widgets/app_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OtherFeesCard extends StatefulWidget {
  const OtherFeesCard({super.key, required this.bloc});

  final StudentDashboardBloc bloc;

  @override
  State<OtherFeesCard> createState() => _OtherFeesCardState();
}

class _OtherFeesCardState extends State<OtherFeesCard> {
  static const Color _primary = Color(0xFF6D4AFF);
  static const Color _green = Color(0xFF16A34A);
  static const Color _red = Color(0xFFDC2626);
  static const Color _dark = Color(0xFF172033);
  static const Color _grey = Color(0xFF64748B);

  static const OtherFees _emptyFees = OtherFees(
    total: 0,
    paid: 0,
    pending: 0,
    fees: [],
    certificates: [],
    receipts: [],
  );

  bool _showHistory = false;
  bool _showCertificates = false;
  bool _loaderOpen = false;
  final ReceiptDownloadBloc _receiptBloc = ReceiptDownloadBloc();
  final PayFeesBloc _payBloc = PayFeesBloc();

  @override
  void dispose() {
    _receiptBloc.close();
    _payBloc.close();
    super.dispose();
  }

  String _rs(num v) => '₹ ${v.toInt()}';

  void _startPay(OtherCourse course, List<OtherDemand> demands) {
    if (demands.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _showCertificates
                ? 'No certificate fees pending for this course'
                : 'No other fees pending for this course',
          ),
        ),
      );
      return;
    }
    _payBloc.add(StartPay(PayRequest(
      type: _showCertificates ? PayType.certificate : PayType.otherFees,
      amount: demands.fold<num>(0, (sum, d) => sum + d.totalOutstanding),
      courseId: course.courseId == 0 ? null : course.courseId,
      items: demands
          .map((d) => PayItem(id: d.demandId, amount: d.totalOutstanding))
          .toList(),
    )));
  }

  void _showLoader() {
    if (_loaderOpen) return;
    _loaderOpen = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }

  void _hideLoader() {
    if (!_loaderOpen) return;
    _loaderOpen = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<void> _info(String title, String message) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );

    Future<void> _confirm(PayRequest request) async {
    final isCert = request.type == PayType.certificate;
    final ids = request.items.map((e) => e.id).join(', ');
    final ok = await AppConfirmDialog.show(
      context,
      icon: Icons.payments_rounded,
      title: 'Confirm Payment',
      subtitle: _rs(request.amount),
      message: 'You are about to pay ${_rs(request.amount)} for '
          '${isCert ? 'certificate fees' : 'other fees'}.'
          '\nDemand IDs: $ids'
          '\n\nDo you want to proceed?',
      confirmText: 'Confirm & Pay',
      compact: true,    
    );
    if (ok) _payBloc.add(ConfirmPay(request));
  }

  Future<void> _success(num amount) async {
    await _info(
      'Payment Successful',
      'Your payment of ${_rs(amount)} was successful.',
    );
    if (mounted) widget.bloc.add(const LoadStudentDashboard());
  }

  void _onPayState(PayFeesState state) {
    if (state is PayFeesLoading) {
      _showLoader();
      return;
    }
    _hideLoader();
    if (state is PayFeesRestricted) {
      _info('Payment Restriction', state.message);
    } else if (state is PayFeesReady) {
      _confirm(state.request);
    } else if (state is PayFeesLoaded) {
      _success(state.amount);
    } else if (state is PayFeesFailed) {
      _info('Payment Failed', state.message);
    }
  }

  Widget _amountColumn(String label, String value, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: _grey)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      );

  Widget _tab(
    String text,
    bool selected,
    VoidCallback onTap, {
    bool small = false,
  }) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: small ? 8 : 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? _primary : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? _primary : const Color(0xFFE8EAF0),
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: small ? 12 : 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : _dark,
              ),
            ),
          ),
        ),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _grey),
          ),
        ),
      );

  Widget _payButton(String text, VoidCallback onTap) => ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(text, style: const TextStyle(fontSize: 11)),
      );

  Widget _dueRow(OtherDueItem item) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _dark,
                    ),
                  ),
                  const Text(
                    'Due: OverDue',
                    style: TextStyle(fontSize: 12, color: _red),
                  ),
                  if (item.subtitle.isNotEmpty)
                    Text(
                      item.subtitle,
                      style: const TextStyle(fontSize: 12, color: _grey),
                    ),
                ],
              ),
            ),
            Text(
              _rs(item.amount),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _red,
              ),
            ),
          ],
        ),
      );

  Widget _demandBlock(OtherCourse course, OtherDemand demand) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE8EAF0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Demand #${demand.demandId} - Total: ${_rs(demand.totalAmount)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _grey,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _payButton(
                  'Pay Now (Demand)',
                  () => _startPay(course, [demand]),
                ),
              ],
            ),
            ...demand.items.map(_dueRow),
          ],
        ),
      );

  Widget _courseBlock(OtherCourse course) {
    final demands =
        course.demands.where((d) => d.totalOutstanding > 0).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  course.courseName.isEmpty ? 'Course' : course.courseName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _dark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _payButton('Pay Now (Course)', () => _startPay(course, demands)),
            ],
          ),
          ...demands.map((d) => _demandBlock(course, d)),
        ],
      ),
    );
  }

  Widget _downloadButton(FeeReceiptItem item) =>
      BlocBuilder<ReceiptDownloadBloc, ReceiptDownloadState>(
        bloc: _receiptBloc,
        builder: (context, state) {
          final busy = state is ReceiptDownloadLoading &&
              state.receiptNumber == item.number;
          return Material(
            color: _primary.withOpacity(0.12),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap:
                  busy ? null : () => _receiptBloc.add(DownloadReceipt(item)),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          size: 22,
                          color: _primary,
                        ),
                ),
              ),
            ),
          );
        },
      );

  Widget _receiptRow(FeeReceiptItem item) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.number,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _dark,
                    ),
                  ),
                  Text(
                    '${item.date} • ${item.type}',
                    style: const TextStyle(fontSize: 12, color: _grey),
                  ),
                ],
              ),
            ),
            Text(
              _rs(item.amount),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _dark,
              ),
            ),
            const SizedBox(width: 8),
            _downloadButton(item),
          ],
        ),
      );

  Widget _body(OtherFees data) {
    if (_showHistory) {
      if (data.receipts.isEmpty) return _empty('No payment history');
      return Column(children: data.receipts.map(_receiptRow).toList());
    }
    final courses = (_showCertificates
            ? data.certificateCourses
            : data.feeCourses)
        .where((c) => c.hasOutstanding)
        .toList();
    return Column(
      children: [
        Row(
          children: [
            _tab(
              'Other Fees',
              !_showCertificates,
              () => setState(() => _showCertificates = false),
              small: true,
            ),
            const SizedBox(width: 8),
            _tab(
              'Certificates',
              _showCertificates,
              () => setState(() => _showCertificates = true),
              small: true,
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (courses.isEmpty)
          _empty('No due payments for fees or certificates')
        else
          ...courses.map(_courseBlock),
      ],
    );
  }

  Widget _content(StudentDashboardState state) {
    final data = state is StudentDashboardLoaded
        ? state.otherFees
        : (state is StudentDashboardFailed ? null : _emptyFees);
    if (data != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _amountColumn('Total Fee', _rs(data.total), _dark),
              _amountColumn('Paid', _rs(data.paid), _green),
              _amountColumn('Pending', _rs(data.pending), _red),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _tab(
                'Due Payments',
                !_showHistory,
                () => setState(() => _showHistory = false),
              ),
              const SizedBox(width: 10),
              _tab(
                'Payment History',
                _showHistory,
                () => setState(() => _showHistory = true),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _body(data),
        ],
      );
    }
    if (state is StudentDashboardFailed) return _empty(state.message);
    return _empty('Unable to load other fees');
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
        listeners: [
          BlocListener<ReceiptDownloadBloc, ReceiptDownloadState>(
            bloc: _receiptBloc,
            listener: (context, state) {
              if (state is ReceiptDownloadFailed) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message)),
                );
              }
            },
          ),
          BlocListener<PayFeesBloc, PayFeesState>(
            bloc: _payBloc,
            listener: (context, state) => _onPayState(state),
          ),
        ],
        child: BlocBuilder<StudentDashboardBloc, StudentDashboardState>(
          bloc: widget.bloc,
          builder: (context, state) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE8EAF0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Other Fees Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _dark,
                  ),
                ),
                const Text(
                  'Other Fees & Certificates',
                  style: TextStyle(fontSize: 12, color: _grey),
                ),
                const SizedBox(height: 14),
                _content(state),
              ],
            ),
          ),
        ),
      );
}