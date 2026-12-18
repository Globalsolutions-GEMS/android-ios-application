import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Student/Attendance/Bloc/attendance_summary_bloc.dart';
import 'package:erp_app/Features/Student/Attendance/Bloc/attendance_summary_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Overall Attendance, Pending Fees and Announcements cards
class StudentSummaryCards extends StatelessWidget {
  const StudentSummaryCards({
    super.key,
    required this.attendanceBloc,
    required this.dashboardBloc,
  });

  final AttendanceSummaryBloc attendanceBloc;
  final StudentDashboardBloc dashboardBloc;

  static const Color _green = Color(0xFF16A34A);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _red = Color(0xFFDC2626);
  static const Color _purple = Color(0xFF6D4AFF);

  // Same thresholds as web
  (String, Color) _attendanceStatus(double percent) {
    if (percent >= 75) return ('Excellent Attendance', _green);
    if (percent >= 60) return ('Good Attendance', _green);
    if (percent >= 50) return ('Needs Improvement', _orange);
    return ('Low Attendance', _red);
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String value,
    required String note,
    required Color color,
    Widget? action,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 10),
              action,
            ],
          ],
        ),
      );

  Widget _attendanceCard() =>
      BlocBuilder<AttendanceSummaryBloc, AttendanceSummaryState>(
        bloc: attendanceBloc,
        builder: (context, state) {
          var value = '--';
          var note = 'Loading...';
          var color = const Color(0xFF64748B);
          if (state is AttendanceSummaryLoaded) {
            final percent =
                double.parse((state.ratio * 100).toStringAsFixed(1));
            final status = _attendanceStatus(percent);
            value = '$percent%';
            note = status.$1;
            color = status.$2;
          } else if (state is AttendanceSummaryFailed) {
            note = 'Unable to load';
            color = _red;
          }
          return _card(
            icon: Icons.event_available_rounded,
            title: 'Overall Attendance',
            value: value,
            note: note,
            color: color,
          );
        },
      );

  Widget _payNowButton(BuildContext context) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Online payment will be available soon'),
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _purple,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Pay Now', style: TextStyle(fontSize: 12)),
        ),
      );

  Widget _feesCard(BuildContext context, StudentDashboardState state) {
    var value = '--';
    var note = 'Loading...';
    var color = const Color(0xFF64748B);
    var showPay = false;
    if (state is StudentDashboardLoaded) {
      final fees = state.pendingFees;
      if (fees == null) {
        note = 'Unable to load';
        color = _red;
      } else {
        value = '₹ ${fees.amount.toInt()}';
        note = fees.statusText;
        color = fees.hasDue ? _red : _green;
        showPay = fees.hasDue;
      }
    } else if (state is StudentDashboardFailed) {
      note = 'Unable to load';
      color = _red;
    }
    return _card(
      icon: Icons.account_balance_wallet_rounded,
      title: 'Pending Fees',
      value: value,
      note: note,
      color: color,
      action: showPay ? _payNowButton(context) : null,
    );
  }

  Widget _announcementCard(StudentDashboardState state) {
    var value = '--';
    var note = 'Loading...';
    if (state is StudentDashboardLoaded) {
      final info = state.announcements;
      if (info == null) {
        note = 'Unable to load';
      } else {
        value = '${info.count}';
        final title = info.firstTitle;
        note = title == null
            ? 'No announcements yet'
            : (title.length > 40 ? '${title.substring(0, 40)}...' : title);
      }
    } else if (state is StudentDashboardFailed) {
      note = 'Unable to load';
    }
    return _card(
      icon: Icons.campaign_rounded,
      title: 'Announcements',
      value: value,
      note: note,
      color: _purple,
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<StudentDashboardBloc, StudentDashboardState>(
        bloc: dashboardBloc,
        builder: (context, state) => Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _attendanceCard()),
                  const SizedBox(width: 12),
                  Expanded(child: _feesCard(context, state)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: _announcementCard(state)),
          ],
        ),
      );
}