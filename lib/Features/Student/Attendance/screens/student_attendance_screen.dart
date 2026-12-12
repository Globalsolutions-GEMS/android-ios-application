import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import '../Bloc/student_attendance_bloc.dart';
import '../Bloc/student_attendance_event.dart';
import '../Bloc/student_attendance_state.dart';
import '../model/student_attendance_model.dart';
import '../../Workspace/model/student_subject_model.dart';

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
const List<String> _days = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday',
  'Friday', 'Saturday', 'Sunday',
];

BoxDecoration _cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _border),
    );

class StudentAttendanceScreen extends StatelessWidget {
  const StudentAttendanceScreen({super.key, required this.subject});

  final StudentSubject subject;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Load all records of the subject
      create: (_) => StudentAttendanceBloc()
        ..add(LoadStudentAttendance(
          DateTime(2000),
          DateTime(2100),
          subjectId: subject.id,
        )),
      child: Scaffold(
        backgroundColor: _page,
        appBar: AppBar(
          title: Text(
            subject.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.white,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          shape: const Border(bottom: BorderSide(color: _border)),
        ),
        body: BlocBuilder<StudentAttendanceBloc, StudentAttendanceState>(
          builder: (context, state) {
            if (state is StudentAttendanceFailed) {
              return _message(Icons.error_outline_rounded, state.message);
            }
            if (state is! StudentAttendanceLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: _primary),
              );
            }

            final data = state.data;
            if (data.rows.isEmpty) {
              return _message(
                Icons.event_busy_rounded,
                'No attendance records found.',
              );
            }

            final statuses =
                data.rows.expand((row) => row.slots.values).toList();
            // Latest date first
            final rows = data.rows.reversed.toList();

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return _summary(statuses, rows.first.rollNo);
                return _dateCard(rows[index - 1], data.slotNames);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _summary(List<String> statuses, String rollNo) {
    int count(String code) => statuses.where((s) => s == code).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _statBox('Present', count('P'), _green),
              const SizedBox(width: 10),
              _statBox('Absent', count('A'), _red),
              const SizedBox(width: 10),
              _statBox('Not Marked', count('NM'), _muted),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Roll No: $rollNo',
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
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

  Widget _dateCard(StudentAttendanceRow row, List<String> slotNames) {
    // Only the slots of this date, in order
    final slots = slotNames.where(row.slots.containsKey).toList();
    final present = row.slots.values.where((s) => s == 'P').length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '${row.date.day}',
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _months[row.date.month - 1],
                  style: const TextStyle(color: _primary, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_days[row.date.weekday - 1]}, ${row.date.year}',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$present/${slots.length} Present',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Chips move to the next line automatically
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in slots) _chip(slot, row.slots[slot]!),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String slot, String status) {
    final color = status == 'P' ? _green : (status == 'A' ? _red : _muted);
    final label =
        status == 'P' ? 'Present' : (status == 'A' ? 'Absent' : 'Not Marked');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        '$slot · $label',
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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