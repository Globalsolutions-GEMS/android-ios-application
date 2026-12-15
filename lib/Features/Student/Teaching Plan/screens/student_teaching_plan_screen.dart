import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Bloc/student_teaching_plan_bloc.dart';
import '../Bloc/student_teaching_plan_event.dart';
import '../Bloc/student_teaching_plan_state.dart';
import '../model/student_teaching_plan_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);

const int _pageSize = 10;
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

/// Student > Workspace > Teaching Plan (read-only).
class StudentTeachingPlanScreen extends StatelessWidget {
  const StudentTeachingPlanScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.courseId,
    required this.courseName,
    this.academicSessionId,
  });

  final int subjectId;
  final String subjectName;
  final int courseId;
  final String courseName;
  final int? academicSessionId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentTeachingPlanBloc(
        subjectId: subjectId,
        courseId: courseId,
        academicSessionId: academicSessionId,
      ),
      child: _TeachingPlanView(
        subjectName: subjectName,
        courseName: courseName,
      ),
    );
  }
}

class _TeachingPlanView extends StatefulWidget {
  const _TeachingPlanView({
    required this.subjectName,
    required this.courseName,
  });

  final String subjectName;
  final String courseName;

  @override
  State<_TeachingPlanView> createState() => _TeachingPlanViewState();
}

class _TeachingPlanViewState extends State<_TeachingPlanView> {
  final _search = TextEditingController();

  // Default range: 1st of this month -> today
  late DateTime _from = _monthStart();
  late DateTime _to = _today();
  String? _fromError, _toError;
  int _currentPage = 0;
  String _query = '';

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime _monthStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFrom) async {
    // From can't pass To, To can't be before From
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: isFrom ? DateTime(2000) : _from,
      lastDate: isFrom ? _to : DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      isFrom ? _from = picked : _to = picked;
      _fromError = _toError = null;
      _currentPage = 0;
      _query = '';
      _search.clear();
    });
    // Old result should not stay after a date change
    context.read<StudentTeachingPlanBloc>().add(
          const ClearStudentTeachingPlan(),
        );
  }

  void _show() {
    setState(() {
      _currentPage = 0;
      _query = '';
      _search.clear();
    });
    context
        .read<StudentTeachingPlanBloc>()
        .add(LoadStudentTeachingPlan(_from, _to));
  }

  void _cancel() {
    // Back to the default range
    setState(() {
      _from = _monthStart();
      _to = _today();
      _fromError = _toError = null;
      _currentPage = 0;
      _query = '';
      _search.clear();
    });
    context.read<StudentTeachingPlanBloc>().add(
          const ClearStudentTeachingPlan(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        title: const Text(
          'Teaching Plan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        shape: const Border(bottom: BorderSide(color: _border)),
      ),
      body: BlocBuilder<StudentTeachingPlanBloc, StudentTeachingPlanState>(
        builder: (context, state) {
          final loading = state is StudentTeachingPlanLoading;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _infoBanner(),
              const SizedBox(height: 12),
              _filterCard(loading),
              const SizedBox(height: 16),
              if (loading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: _primary),
                  ),
                ),
              if (state is StudentTeachingPlanFailed)
                _message(Icons.error_outline_rounded, state.message),
              if (state is StudentTeachingPlanLoaded) ..._results(state.plans),
            ],
          );
        },
      ),
    );
  }

  Widget _infoBanner() {
    const style = TextStyle(color: _ink, fontSize: 13);
    const bold = TextStyle(
      color: _ink,
      fontSize: 13,
      fontWeight: FontWeight.w800,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _primary.withValues(alpha: 0.25)),
      ),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            const TextSpan(text: 'Teaching Plan for Subject: '),
            TextSpan(
              text: widget.subjectName.isEmpty ? 'N/A' : widget.subjectName,
              style: bold,
            ),
            const TextSpan(text: ' and Course: '),
            TextSpan(
              text: widget.courseName.isEmpty ? 'N/A' : widget.courseName,
              style: bold,
            ),
          ],
        ),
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
                flex: 2,
                child: FilledButton(
                  onPressed: loading ? null : _show,
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    minimumSize: const Size.fromHeight(46),
                    shape: shape,
                  ),
                  child: const Text('Show Teaching Plan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateField(String label, DateTime value, String? error, bool isFrom) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InkWell(
      onTap: () => _pickDate(isFrom),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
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
          _fmtDate(value),
          style: const TextStyle(
            color: _ink,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  List<Widget> _results(List<StudentTeachingPlan> plans) {
    if (plans.isEmpty) {
      return [
        _message(
          Icons.event_busy_rounded,
          'No Teaching Plan available for the selected date range.',
        ),
      ];
    }

    // Search over unit, topic and date text
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? plans
        : plans.where((p) {
            final date = p.plannedDate == null ? '' : _fmtDate(p.plannedDate!);
            return p.unitName.toLowerCase().contains(q) ||
                p.topicName.toLowerCase().contains(q) ||
                date.toLowerCase().contains(q);
          }).toList();

    final totalPages = (filtered.length / _pageSize).ceil();
    final page = _currentPage.clamp(0, totalPages == 0 ? 0 : totalPages - 1);
    final start = page * _pageSize;
    final pageRows = filtered.skip(start).take(_pageSize).toList();

    return [
      _searchBar(),
      const SizedBox(height: 12),
      if (filtered.isEmpty)
        _message(
          Icons.search_off_rounded,
          'No teaching plan matches your search.',
        ),
      for (var i = 0; i < pageRows.length; i++) ...[
        _planCard(pageRows[i], start + i + 1),
        const SizedBox(height: 10),
      ],
      if (totalPages > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed:
                  page > 0 ? () => setState(() => _currentPage = page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '${page + 1} / $totalPages',
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              onPressed: page < totalPages - 1
                  ? () => setState(() => _currentPage = page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
    ];
  }

  Widget _searchBar() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color),
        );
    return TextField(
      controller: _search,
      onChanged: (value) => setState(() {
        _query = value;
        _currentPage = 0;
      }),
      textInputAction: TextInputAction.search,
      style: const TextStyle(color: _ink, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search unit, topic or date',
        hintStyle: const TextStyle(color: _muted, fontSize: 14),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search_rounded, color: _muted, size: 20),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                color: _muted,
                onPressed: () => setState(() {
                  _query = '';
                  _currentPage = 0;
                  _search.clear();
                }),
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        enabledBorder: border(_border),
        focusedBorder: border(_primary),
      ),
    );
  }

  Widget _planCard(StudentTeachingPlan plan, int number) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 28,
            width: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: _primary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Unit name
                Text(
                  plan.unitName.isEmpty ? '—' : plan.unitName,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                // Topic name
                Text(
                  plan.topicName.isEmpty ? '—' : plan.topicName,
                  style: const TextStyle(color: _muted, fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.event_rounded,
                      size: 15,
                      color: _primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      plan.plannedDate == null
                          ? '—'
                          : _fmtDate(plan.plannedDate!),
                      style: const TextStyle(
                        color: _primary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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