import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Bloc/attendance_summary_bloc.dart';
import '../Bloc/attendance_summary_event.dart';
import '../Bloc/attendance_summary_state.dart';
import '../model/student_attendance_model.dart';
import 'student_attendance_screen.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _deep = Color(0xFF2E1A87);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _green = Color(0xFF16A34A);
const Color _orange = Color(0xFFF59E0B);
const Color _red = Color(0xFFDC2626);

// 75% and above green, 60% to 74% orange, below 60% red
Color _colorFor(double ratio) {
  if (ratio >= 0.75) return _green;
  if (ratio >= 0.60) return _orange;
  return _red;
}

class AttendanceOverviewScreen extends StatelessWidget {
  const AttendanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          AttendanceSummaryBloc()..add(const LoadAttendanceSummary()),
      child: Scaffold(
        backgroundColor: _page,
        appBar: AppBar(
          title: const Text(
            'Attendance Details',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: _page,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        body: BlocBuilder<AttendanceSummaryBloc, AttendanceSummaryState>(
          builder: (context, state) {
            if (state is AttendanceSummaryFailed) {
              return _message(Icons.error_outline_rounded, state.message);
            }
            if (state is! AttendanceSummaryLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: _primary),
              );
            }
            if (state.subjects.isEmpty) {
              return _message(Icons.menu_book_rounded, 'No subjects assigned.');
            }

            // Subjects with lectures come first
            final subjects = [
              ...state.subjects.where((s) => s.total > 0),
              ...state.subjects.where((s) => s.total == 0),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                _heroCard(state),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Text(
                      'My Subjects',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${subjects.length}',
                        style: const TextStyle(
                          color: _primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final item in subjects) _subjectCard(context, item),
              ],
            );
          },
        ),
      ),
    );
  }

    Widget _heroCard(AttendanceSummaryLoaded state) {
    final total = state.total;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: state.ratio,
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
                Center(
                  child: Text(
                    total == 0 ? '--' : '${(state.ratio * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Attendance',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _countRow('Present', state.present),
                const SizedBox(height: 5),
                _countRow('Absent', total - state.present),
                const SizedBox(height: 5),
                _countRow('Total Lectures', total),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _countRow(String label, int value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _subjectCard(BuildContext context, SubjectAttendance item) {
    final marked = item.total > 0;
    final color = marked ? _colorFor(item.ratio) : _muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: _ink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StudentAttendanceScreen(subject: item.subject),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          Icon(Icons.menu_book_rounded, color: color, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.subject.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            marked
                                ? 'Present ${item.present} of ${item.total}'
                                : 'No lectures yet',
                            style:
                                const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (marked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${(item.ratio * 100).round()}%',
                          style: TextStyle(
                            color: color,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const Icon(Icons.chevron_right_rounded, color: _muted),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: item.ratio,
                  minHeight: 8,
                  color: color,
                  backgroundColor: _border,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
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
}