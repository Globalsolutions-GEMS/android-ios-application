import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/theme/app_theme.dart';
import 'student_assignment_submit_screen.dart';
import '../Bloc/student_assignment_list_bloc.dart';
import '../Bloc/student_assignment_list_event.dart';
import '../Bloc/student_assignment_list_state.dart';
import '../model/student_assignment_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _green = Color(0xFF16A34A);
const Color _red = Color(0xFFDC2626);
const int _pageSize = 10;

String _fmtDate(DateTime? d) => d == null
    ? '-'
    : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class StudentAssignmentListScreen extends StatelessWidget {
  const StudentAssignmentListScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.courseName,
  });

  final int subjectId;
  final String subjectName;
  final String courseName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentAssignmentListBloc()
        ..add(LoadStudentAssignments(subjectId)),
      child: _ListView(
        subjectId: subjectId,
        subjectName: subjectName,
        courseName: courseName,
      ),
    );
  }
}

class _ListView extends StatefulWidget {
  const _ListView({
    required this.subjectId,
    required this.subjectName,
    required this.courseName,
  });

  final int subjectId;
  final String subjectName;
  final String courseName;

  @override
  State<_ListView> createState() => _ListViewState();
}

class _ListViewState extends State<_ListView> {
  int _currentPage = 0;

    void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: _red,
      ));
  }

   Future<void> _onAction(StudentAssignment a, bool submitted) async {
    // Same checks and messages as web
    if (submitted) {
      _toast('This assignment is already submitted.');
      return;
    }
    if (a.isExpired) {
      _toast('Due date has passed. Submission is not allowed.');
      return;
    }
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentAssignmentSubmitScreen(
          assignment: a,
          subjectName: widget.subjectName,
          courseName: widget.courseName,
        ),
      ),
    );
    // Reload so the button becomes "Submitted Assignment"
    if (done == true && mounted) {
      context
          .read<StudentAssignmentListBloc>()
          .add(LoadStudentAssignments(widget.subjectId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        title: const Text(
          'Assignments',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: _border)),
      ),
      body: BlocBuilder<StudentAssignmentListBloc, StudentAssignmentListState>(
        builder: (context, state) {
          if (state is StudentAssignmentListFailed) {
            return _error(context, state.message);
          }
          if (state is! StudentAssignmentListLoaded) {
            return const Center(
              child: CircularProgressIndicator(color: _primary),
            );
          }
          return _content(state);
        },
      ),
    );
  }

  Widget _content(StudentAssignmentListLoaded state) {
    final total = state.assignments.length;
    final totalPages = (total / _pageSize).ceil();
    final start = _currentPage * _pageSize;
    final items = state.assignments.skip(start).take(_pageSize).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _banner(),
        const SizedBox(height: 14),
        if (total == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'No assignments found for this subject.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 14),
            ),
          ),
        for (var i = 0; i < items.length; i++)
          _card(
            start + i + 1,
            items[i],
            state.submittedIds.contains(items[i].assignmentId),
          ),
        if (totalPages > 1)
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
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(color: Color(0xFF075985), fontSize: 13.5),
          children: [
            const TextSpan(text: 'Assignments for Subject: '),
            TextSpan(
              text: widget.subjectName,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const TextSpan(text: ' and Course: '),
            TextSpan(
              text: widget.courseName,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(int srNo, StudentAssignment a, bool submitted) {
    final overdue = a.isExpired && !submitted;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: _primary.withValues(alpha: 0.12),
                child: Text(
                  '$srNo',
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  a.title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _info(Icons.grade_outlined, 'Marks',
                  a.marks == a.marks.roundToDouble()
                      ? a.marks.toInt().toString()
                      : a.marks.toString(),
                  _ink),
              const SizedBox(width: 10),
              _info(Icons.event_outlined, 'Due Date', _fmtDate(a.dueDate),
                  overdue ? _red : _ink),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: submitted
                ? OutlinedButton.icon(
                    onPressed: () => _onAction(a, true),
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text('Submitted Assignment'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green,
                      side: const BorderSide(color: _green, width: 1.2),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: () => _onAction(a, false),
                    style: FilledButton.styleFrom(
                      backgroundColor: _primary,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Reply Assignment'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _page,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: _muted),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _error(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: _red, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context
                  .read<StudentAssignmentListBloc>()
                  .add(LoadStudentAssignments(widget.subjectId)),
              style: FilledButton.styleFrom(backgroundColor: _primary),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}