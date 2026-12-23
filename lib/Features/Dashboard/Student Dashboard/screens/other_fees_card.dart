import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';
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
  final ReceiptDownloadBloc _receiptBloc = ReceiptDownloadBloc();

  @override
  void dispose() {
    _receiptBloc.close();
    super.dispose();
  }

  String _rs(num v) => '₹ ${v.toInt()}';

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

  Widget _dueRow(OtherDueItem item) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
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
    final items = _showCertificates ? data.certificates : data.fees;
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
        if (items.isEmpty)
          _empty('No due payments for fees or certificates')
        else
          ...items.map(_dueRow),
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
  Widget build(BuildContext context) =>
      BlocListener<ReceiptDownloadBloc, ReceiptDownloadState>(
        bloc: _receiptBloc,
        listener: (context, state) {
          if (state is ReceiptDownloadFailed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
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