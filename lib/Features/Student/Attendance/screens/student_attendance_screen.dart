import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import '../Bloc/student_attendance_bloc.dart';
import '../Bloc/student_attendance_event.dart';
import '../Bloc/student_attendance_state.dart';
import '../model/student_attendance_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _green = Color(0xFF16A34A);
const Color _red = Color(0xFFDC2626);

const int _pageSize = 10;
const double _srW = 44, _dateW = 104, _rollW = 56, _slotMinW = 78;
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

BoxDecoration _cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _border),
    );

class StudentAttendanceScreen extends StatelessWidget {
  const StudentAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentAttendanceBloc(),
      child: const _AttendanceView(),
    );
  }
}

class _AttendanceView extends StatefulWidget {
  const _AttendanceView();

  @override
  State<_AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<_AttendanceView> {
  DateTime? _from, _to;
  String? _fromError, _toError;
  int _currentPage = 0;

  bool get _wrongRange =>
      _from != null && _to != null && _to!.isBefore(_from!);

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      isFrom ? _from = picked : _to = picked;
      _fromError = _from == null ? 'From Date is required.' : null;
      _toError = _wrongRange ? 'To Date must be after From Date.' : null;
    });
    // Old result should not stay after a date change
    context.read<StudentAttendanceBloc>().add(const ClearStudentAttendance());
  }

  void _view() {
    setState(() {
      _currentPage = 0;
      _fromError = _from == null ? 'From Date is required.' : null;
      _toError = _to == null
          ? 'To Date is required.'
          : (_wrongRange ? 'To Date must be after From Date.' : null);
    });
    if (_fromError == null && _toError == null) {
      context
          .read<StudentAttendanceBloc>()
          .add(LoadStudentAttendance(_from!, _to!));
    }
  }

  void _cancel() {
    setState(() {
      _from = _to = null;
      _fromError = _toError = null;
      _currentPage = 0;
    });
    context.read<StudentAttendanceBloc>().add(const ClearStudentAttendance());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
          appBar: AppBar(
          title: const Text(
          'Attendance Details',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),  
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Dark status bar icons on white
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        shape: const Border(bottom: BorderSide(color: _border)),
      ),
      body: BlocBuilder<StudentAttendanceBloc, StudentAttendanceState>(
        builder: (context, state) {
          final loading = state is StudentAttendanceLoading;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _filterCard(loading),
              const SizedBox(height: 16),
              if (loading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: _primary),
                  ),
                ),
              if (state is StudentAttendanceFailed)
                _message(Icons.error_outline_rounded, state.message),
              if (state is StudentAttendanceLoaded) ..._results(state.data),
            ],
          );
        },
      ),
    );
  }

  Widget _filterCard(bool loading) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dateField('From Date', _from, _fromError, true),
              ),
              const SizedBox(width: 10),
              Expanded(child: _dateField('To Date', _to, _toError, false)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: loading ? null : _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _muted,
                    side: const BorderSide(color: _border),
                    minimumSize: const Size.fromHeight(46),
                    shape: shape,
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: loading ? null : _view,
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    minimumSize: const Size.fromHeight(46),
                    shape: shape,
                  ),
                  child: const Text('View'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

    Widget _dateField(String label, DateTime? value, String? error, bool isFrom) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InkWell(
      onTap: () => _pickDate(isFrom),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: '$label *',
          labelStyle: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w600,
          ),
          errorText: error,
          errorMaxLines: 2,
          isDense: true,
          suffixIcon: const Icon(
            Icons.calendar_today_rounded,
            size: 18,
            color: _primary,
          ),
          enabledBorder: border(_primary, 1.5),
          focusedBorder: border(_primary, 2),
          errorBorder: border(_red, 1.5),
          focusedErrorBorder: border(_red, 2),
        ),
        child: Text(
          value == null ? '' : _fmtDate(value),
          style: const TextStyle(
            color: _ink,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
  List<Widget> _results(StudentAttendanceData data) {
    if (data.rows.isEmpty) {
      return [
        _message(
          Icons.event_busy_rounded,
          'No attendance records found for the selected date range.',
        ),
      ];
    }

    // Summary counts over all slots
    int present = 0, absent = 0, notMarked = 0;
    for (final row in data.rows) {
      for (final slot in data.slotNames) {
        final s = row.slots[slot] ?? 'NM';
        if (s == 'P') {
          present++;
        } else if (s == 'A') {
          absent++;
        } else {
          notMarked++;
        }
      }
    }

    final totalPages = (data.rows.length / _pageSize).ceil();
    final start = _currentPage * _pageSize;
    final rows = data.rows.skip(start).take(_pageSize).toList();

    return [
      Row(
        children: [
          _statBox('Present', present, _green),
          const SizedBox(width: 10),
          _statBox('Absent', absent, _red),
          const SizedBox(width: 10),
          _statBox('Not Marked', notMarked, _muted),
        ],
      ),
      const SizedBox(height: 14),
      _table(rows, data.slotNames, start),
      if (totalPages > 1) ...[
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _currentPage > 0
                  ? () => setState(() => _currentPage--)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '${_currentPage + 1} / $totalPages',
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              onPressed: _currentPage < totalPages - 1
                  ? () => setState(() => _currentPage++)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ];
  }

  Widget _statBox(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _table(
    List<StudentAttendanceRow> rows,
    List<String> slotNames,
    int start,
  ) {
    return Container(
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, box) {
          // Slots share the free width; scroll sideways only if too narrow
          final fixed = _srW + _dateW + _rollW;
          final slotW = math.max(
            _slotMinW,
            (box.maxWidth - fixed) / math.max(slotNames.length, 1),
          );
          final tableW = fixed + slotW * slotNames.length;

          Widget cell(double w, Widget child) => SizedBox(
                width: w,
                child: Center(child: child),
              );

          Widget header(String text) => Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              );

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableW,
              child: Column(
                children: [
                  Container(
                    color: _primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        cell(_srW, header('Sr.\nNo')),
                        cell(_dateW, header('Attendance\nDate')),
                        cell(_rollW, header('Roll\nNo')),
                        for (final slot in slotNames)
                          cell(slotW, header(slot)),
                      ],
                    ),
                  ),
                  for (var i = 0; i < rows.length; i++)
                    Container(
                      color: i.isEven ? Colors.white : const Color(0xFFF8F7FF),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          cell(
                            _srW,
                            Text(
                              '${start + i + 1}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          cell(
                            _dateW,
                            Text(
                              _fmtDate(rows[i].date),
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          cell(
                            _rollW,
                            Text(
                              rows[i].rollNo,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          for (final slot in slotNames)
                            cell(slotW, _badge(rows[i].slots[slot] ?? 'NM')),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _badge(String status) {
    final color = status == 'P' ? _green : (status == 'A' ? _red : _muted);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: status == 'NM' ? 7 : 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status == 'NM' ? 'Not Marked' : status,
        style: TextStyle(
          color: Colors.white,
          fontSize: status == 'NM' ? 10 : 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 44, color: _muted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}