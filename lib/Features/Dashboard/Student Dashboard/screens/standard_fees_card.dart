import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Standard Fees card with Due Payments / Payment History tabs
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

  bool _showHistory = false;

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
                  Text(item.dueText,
                      style: const TextStyle(fontSize: 12, color: _red)),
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
                  Text(item.course,
                      style: const TextStyle(fontSize: 12, color: _grey)),
                if (cancelled)
                  const Text('Cancelled',
                      style: TextStyle(fontSize: 11, color: _red)),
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
    if (state is StudentDashboardLoaded && state.standardFees != null) {
      final fees = state.standardFees!;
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
              onPressed: fees.payNowAmount > 0
                  ? () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Online payment will be available soon'),
                        ),
                      )
                  : null,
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
              _tab('Due Payments', !_showHistory,
                  () => setState(() => _showHistory = false)),
              const SizedBox(width: 10),
              _tab('Payment History', _showHistory,
                  () => setState(() => _showHistory = true)),
            ],
          ),
          const SizedBox(height: 6),
          _body(fees),
        ],
      );
    }
       if (state is StudentDashboardFailed) return _empty(state.message);
    if (state is StudentDashboardLoaded) return _empty('Unable to load fees');  
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 30),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  @override
  Widget build(BuildContext context) =>
            BlocBuilder<StudentDashboardBloc, StudentDashboardState>(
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
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(session,
                            style:
                                const TextStyle(fontSize: 11, color: _grey)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _content(state),
              ],
            ),
          );
        },
      );
}