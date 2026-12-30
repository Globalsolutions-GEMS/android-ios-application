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

class StandardFeesCard extends StatefulWidget {
  const StandardFeesCard({super.key, required this.bloc});

  final StudentDashboardBloc bloc;

  @override
  State<StandardFeesCard> createState() => _StandardFeesCardState();
}

class _StandardFeesCardState extends State<StandardFeesCard> {
  static const Color _primary = Color(0xFF6D4AFF);
  static const Color _green = Color(0xFF16A34A);
  static const Color _red = Color(0xFFDC2626);
  static const Color _dark = Color(0xFF172033);
  static const Color _grey = Color(0xFF64748B);

  static const StandardFees _emptyFees = StandardFees(
    totalFee: 0,
    paidAmount: 0,
    pendingAmount: 0,
    sessionName: '',
    dues: [],
    payNowAmount: 0,
    receipts: [],
  );

  bool _showHistory = false;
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

  void _startPay(StandardFees fees) {
    if (fees.isInstallment) {
      if (fees.dueInstallmentIds.isEmpty) return;
      _payBloc.add(StartPay(PayRequest(
        type: PayType.installment,
        amount: fees.payNowAmount,
        items: fees.dueInstallmentIds.map((id) => PayItem(id: id)).toList(),
      )));
      return;
    }
    _payBloc.add(StartPay(PayRequest(
      type: PayType.outstanding,
      amount: fees.payNowAmount,
      items: const [],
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
    final isInstallment = request.type == PayType.installment;
    final ids = request.items.map((e) => e.id).join(', ');
    final ok = await AppConfirmDialog.show(
      context,
      icon: Icons.payments_rounded,
      title: 'Confirm Payment',
      subtitle: _rs(request.amount),
      message: 'You are about to pay ${_rs(request.amount)} for '
          '${isInstallment ? 'due installments' : 'outstanding fees'}.'
          '${isInstallment ? '\nInstallment IDs: $ids' : ''}'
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

  Widget _tab(String text, bool selected, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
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
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : _dark,
              ),
            ),
          ),
        ),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text(text, style: const TextStyle(color: _grey))),
      );

  Widget _dueRow(DueItem item) => Padding(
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
                  const SizedBox(height: 2),
                  Text(
                    item.dueText,
                    style: const TextStyle(fontSize: 12, color: _red),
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

  Widget _receiptRow(FeeReceiptItem item) {
    final cancelled = item.status.toLowerCase().contains('cancel');
    return Padding(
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
                const SizedBox(height: 2),
                Text(
                  '${item.date} • ${item.type}',
                  style: const TextStyle(fontSize: 12, color: _grey),
                ),
                if (item.course.isNotEmpty)
                  Text(
                    item.course,
                    style: const TextStyle(fontSize: 12, color: _grey),
                  ),
                if (cancelled)
                  const Text(
                    'Cancelled',
                    style: TextStyle(fontSize: 11, color: _red),
                  ),
              ],
            ),
          ),
          Text(
            _rs(item.amount),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _green,
            ),
          ),
          const SizedBox(width: 8),
          _downloadButton(item),
        ],
      ),
    );
  }

  Widget _body(StandardFees fees) {
    final list = _showHistory
        ? fees.receipts.map(_receiptRow).toList()
        : fees.dues.map(_dueRow).toList();
    if (list.isEmpty) {
      return _empty(_showHistory ? 'No payment history' : 'No due payments');
    }
    return Column(children: list);
  }

  Widget _content(StudentDashboardState state) {
    final fees = state is StudentDashboardLoaded
        ? state.standardFees
        : (state is StudentDashboardFailed ? null : _emptyFees);
    if (fees != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _amountColumn('Total Fee', _rs(fees.totalFee), _dark),
              _amountColumn('Paid', _rs(fees.paidAmount), _green),
              _amountColumn('Pending', _rs(fees.pendingAmount), _red),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  fees.payNowAmount > 0 ? () => _startPay(fees) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Pay Now ${_rs(fees.payNowAmount)}'),
            ),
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
          const SizedBox(height: 6),
          _body(fees),
        ],
      );
    }
    if (state is StudentDashboardFailed) return _empty(state.message);
    return _empty('Unable to load fees');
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
          builder: (context, state) {
            final session = state is StudentDashboardLoaded
                ? (state.standardFees?.sessionName ?? '')
                : '';
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE8EAF0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Standard Fees',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (session.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            session,
                            style: const TextStyle(fontSize: 11, color: _grey),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _content(state),
                ],
              ),
            );
          },
        ),
      );
}