import 'package:erp_app/Core/Config/dashboard_menu_config.dart';
import 'package:erp_app/Core/theme/app_theme.dart';
import 'package:erp_app/Core/widgets/app_form_fields.dart';
import 'package:erp_app/Core/widgets/quick_link_bookmark_button.dart';
import 'package:erp_app/Features/Faculty/Attendance/Bloc/mark_attendance_bloc.dart';
import 'package:erp_app/Features/Faculty/Attendance/Bloc/mark_attendance_event.dart';
import 'package:erp_app/Features/Faculty/Attendance/Bloc/mark_attendance_state.dart';
import 'package:erp_app/Features/Faculty/Attendance/model/mark_attendance_model.dart';
import 'package:erp_app/Features/Faculty/Attendance/screens/qr_display_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erp_app/Core/widgets/app_dialog.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

class MarkAttendanceScreen extends StatelessWidget {
  const MarkAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          MarkAttendanceBloc()..add(const MarkAttendanceLoadRequested()),
      child: const _MarkAttendanceView(),
    );
  }
}

class _MarkAttendanceView extends StatefulWidget {
  const _MarkAttendanceView();

  @override
  State<_MarkAttendanceView> createState() => _MarkAttendanceViewState();
}

class _MarkAttendanceViewState extends State<_MarkAttendanceView> {
  static const Color _primary = Color(0xFF6D4AFF);
  static const Color _dark = Color(0xFF172033);
  static const Color _grey = Color(0xFF64748B);
  static const Color _border = Color(0xFFD5DAE5);
  static const Color _red = Color(0xFFDC2626);
  static const Color _green = Color(0xFF16A34A);

  // Space between form fields
  static const double _gap = 12;

  static const List<String> _classTypes = [
    'Regular Lecture',
    'Extra Lecture',
    'Alternate Lecture',
  ];

  int? _selectedSessionId;
  DateTime? _selectedDate;
  int? _selectedDayId;
  int _backdatedDays = 0; // from backdated-config API later
  String? _selectedClassType;
  int? _selectedStatusId; // null = use the default status
  int? _selectedGroupIndex; // index in the subject list
  int? _selectedTopic;
  final Set<int> _selectedStudents = {}; // only students not yet marked
  final Map<int, int> _studentStatuses = {}; // studentId -> statusId
  final Map<String, String> _errors = {};

  // Last confirmed attendance: status name -> count (for the popup)
  Map<String, int> _summary = {};

  // Running QR session started from this screen (closed when leaving the module)
  int? _activeQrId;

  @override
  void dispose() {
    final id = _activeQrId;
    if (id != null) {
      () async {
        try {
          await ApiClient().postAuthData(ApiEndPoints.qrClose(id));
        } catch (_) {}
      }();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF0F6),
      appBar: AppBar(
        title: const Text(
          'Mark Attendance',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          QuickLinkBookmarkButton(
            menuUniqueId: menuIdOf('Attendance', 'Mark Attendance'),
          ),
        ],
      ),
      body: BlocConsumer<MarkAttendanceBloc, MarkAttendanceState>(
        // Fires once when a submit result arrives
        listenWhen: (previous, current) =>
            current.submitResult != null &&
            !identical(previous.submitResult, current.submitResult),
        listener: (context, state) {
          final result = state.submitResult!;
          _snack(result.message);
          if (result.success) {
            // Those students are marked now, so clear the selection
            setState(() {
              _selectedStudents.clear();
              _studentStatuses.clear();
            });
            _showSummaryDialog();
          }
        },
        builder: (context, state) {
          if (state is MarkAttendanceLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MarkAttendanceFailure) {
            return Center(child: Text(state.message));
          }

          final statusId =
              _selectedStatusId ?? _defaultStatusId(state.statuses);
          final groups = state.groups;
          final groupIndex =
              (_selectedGroupIndex != null &&
                  _selectedGroupIndex! < groups.length)
              ? _selectedGroupIndex
              : null;
          final subjectHint = state.groupsLoading
              ? 'Loading subjects...'
              : (_selectedSessionId != null &&
                    _selectedDate != null &&
                    groups.isEmpty)
              ? 'No classes found for this day'
              : 'Select Subject';

          // Topic of an already marked lecture is selected automatically
          final effectiveTopic = _effectiveTopic(state);
          final topicValue = state.topics.any((t) => t.id == effectiveTopic)
              ? effectiveTopic
              : null;

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Attendance session
                    AppDropdown<int>(
                      label: 'Attendance Session',
                      hint: 'Select Attendance Session',
                      value: _selectedSessionId,
                      items: [
                        for (final s in state.sessions)
                          AppDropdownItem(value: s.id, label: s.name),
                      ],
                      errorText: _errors['session'],
                      onChanged: (value) {
                        setState(() {
                          _selectedSessionId = value;
                          _resetSubject();
                          _errors.remove('session');
                        });
                        _loadSubjects();
                      },
                    ),
                    const SizedBox(height: _gap),

                    // Attendance date + default status in one row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppPickerField(
                            label: 'Attendance Date',
                            hint: 'Select date',
                            text: _selectedDate == null
                                ? null
                                : _formatDate(_selectedDate!),
                            errorText: _errors['date'],
                            onTap: () => _pickDate(state.days),
                          ),
                        ),
                        const SizedBox(width: _gap),
                        Expanded(
                          // Changing it resets all student statuses
                          child: AppDropdown<int>(
                            label: 'Default Status',
                            hint: 'Select Status',
                            required: false,
                            value: statusId,
                            items: [
                              for (final s in state.statuses)
                                AppDropdownItem(value: s.id, label: s.name),
                            ],
                            onChanged: (value) => setState(() {
                              _selectedStatusId = value;
                              _studentStatuses.clear();
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: _gap),

                    // Class type
                    AppDropdown<String>(
                      label: 'Class Type',
                      hint: 'Select Class Type',
                      value: _selectedClassType,
                      items: [
                        for (final t in _classTypes)
                          AppDropdownItem(value: t, label: t),
                      ],
                      errorText: _errors['classType'],
                      onChanged: (value) => setState(() {
                        _selectedClassType = value;
                        _errors.remove('classType');
                      }),
                    ),
                    const SizedBox(height: _gap),

                    // Subject (from timetable API)
                    AppDropdown<int>(
                      label: 'Subject Name',
                      hint: subjectHint,
                      value: groupIndex,
                      items: [
                        for (var i = 0; i < groups.length; i++)
                          AppDropdownItem(value: i, label: groups[i].label),
                      ],
                      errorText: _errors['subject'] ?? state.groupsError,
                      onChanged: (value) {
                        setState(() {
                          _selectedGroupIndex = value;
                          _selectedTopic = null;
                          _selectedStudents.clear();
                          _studentStatuses.clear();
                          _errors.remove('subject');
                          _errors.remove('topic');
                        });
                        context.read<MarkAttendanceBloc>().add(
                          (value != null &&
                                  _selectedSessionId != null &&
                                  _selectedDate != null)
                              ? MarkAttendanceGroupSelected(
                                  group: groups[value],
                                  sessionId: _selectedSessionId,
                                  date: _formatDate(_selectedDate!),
                                )
                              : const MarkAttendanceGroupSelected(),
                        );
                      },
                    ),
                    const SizedBox(height: _gap),

                    // Topic with covered / required lectures
                    AppDropdown<int>(
                      label: 'Topic Covered',
                      hint: state.studentsLoading
                          ? 'Loading topics...'
                          : 'Select Topic',
                      value: topicValue,
                      items: state.topics.map((t) {
                        final required = t.requiredLectures;
                        final covered = state.topicCoverage[t.id] ?? 0;
                        final done = covered >= required;
                        return AppDropdownItem(
                          value: t.id,
                          label: done
                              ? '${t.name} (Completed - $required/$required)'
                              : '${t.name} ($covered/$required lectures)',
                          enabled: !done, // fully covered topics are disabled
                        );
                      }).toList(),
                      errorText: _errors['topic'],
                      onChanged: (value) {
                        // Same rule as the web
                        if (state.markedStatuses.isNotEmpty &&
                            value != effectiveTopic) {
                          _snack(
                            'Please unmark the attendance first before '
                            'changing the topic.',
                          );
                          return;
                        }
                        setState(() {
                          _selectedTopic = value;
                          _errors.remove('topic');
                        });
                      },
                    ),
                    const SizedBox(height: 18),

                    // Confirm / Generate QR
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: state.submitting ? null : _onConfirm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: state.submitting
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Confirm'),
                          ),
                        ),
                        const SizedBox(width: _gap),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: state.submitting ? null : _onGenerateQr,
                            icon: const Icon(Icons.qr_code_2, size: 20),
                            label: const Text('Generate QR'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _primary,
                              side: const BorderSide(color: _primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Cancel
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: state.submitting ? null : _onCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _grey,
                          side: const BorderSide(color: _border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _gap),
              _card(child: _studentSection(state, statusId)),
            ],
          );
        },
      ),
    );
  }

  // ---------- Student section ----------

  Widget _studentSection(MarkAttendanceState state, int? defaultStatusId) {
    final students = state.students;
    final marked = state.markedStatuses;
    final markedCount = students.where((s) => marked.containsKey(s.id)).length;
    final allSelected =
        students.isNotEmpty &&
        students.every(
          (s) => marked.containsKey(s.id) || _selectedStudents.contains(s.id),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Student Attendance',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
            ),
            if (students.isNotEmpty)
              Text(
                '${markedCount + _selectedStudents.length}/${students.length}  ',
                style: const TextStyle(fontSize: 12, color: _grey),
              ),
            const Text('Select All', style: TextStyle(fontSize: 12, color: _grey)),
            Checkbox(
              value: allSelected,
              onChanged: students.isEmpty
                  ? null
                  : (checked) => setState(() {
                      _selectedStudents.clear();
                      if (checked == true) {
                        _selectedStudents.addAll(
                          students
                              .where((s) => !marked.containsKey(s.id))
                              .map((s) => s.id),
                        );
                      }
                    }),
            ),
          ],
        ),
        const Divider(height: 1, color: _border),
        if (state.studentsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.studentsError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                state.studentsError!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: _red),
              ),
            ),
          )
        else if (students.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                _selectedGroupIndex == null
                    ? 'Please select a subject to view students'
                    : 'No students found for the selected subject',
                style: const TextStyle(fontSize: 13, color: _grey),
              ),
            ),
          )
        else
          ...students.map((s) => _studentTile(s, state, defaultStatusId)),
      ],
    );
  }

  Widget _studentTile(
    StudentModel student,
    MarkAttendanceState state,
    int? defaultStatusId,
  ) {
    final statuses = state.statuses;
    final markedStatusId = state.markedStatuses[student.id];
    final isMarked = markedStatusId != null;
    final selected = _selectedStudents.contains(student.id);
    final statusValue = isMarked
        ? markedStatusId
        : (_studentStatuses[student.id] ?? defaultStatusId);

    String recorded = '';
    if (isMarked) {
      for (final s in statuses) {
        if (s.id == markedStatusId) recorded = s.name;
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(2, 4, 10, 4),
      decoration: BoxDecoration(
        color: isMarked
            ? const Color(0xFFF1F5F9)
            : selected
            ? _primary.withOpacity(0.06)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? _primary.withOpacity(0.5) : _border,
          width: selected ? 1.4 : 1.1,
        ),
      ),
      child: Row(
        children: [
          Checkbox(
            value: isMarked || selected,
            onChanged: isMarked
                ? null
                : (checked) => setState(() {
                    if (checked == true) {
                      _selectedStudents.add(student.id);
                    } else {
                      _selectedStudents.remove(student.id);
                    }
                  }),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.fullName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _dark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Roll No: ${student.rollNumber ?? '-'}  •  '
                  'Div: ${student.sectionName.isEmpty ? '-' : student.sectionName}  •  '
                  'ID: ${student.id}',
                  style: const TextStyle(fontSize: 11, color: _grey),
                ),
                if (isMarked)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Marked  •  Recorded: $recorded',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          DropdownButton<int>(
            value: statuses.any((s) => s.id == statusValue) ? statusValue : null,
            isDense: true,
            underline: const SizedBox.shrink(),
            items: statuses
                .map(
                  (s) => DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name, style: const TextStyle(fontSize: 13)),
                  ),
                )
                .toList(),
            onChanged: isMarked
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _studentStatuses[student.id] = value);
                    }
                  },
          ),
        ],
      ),
    );
  }

  // ---------- Actions ----------

  // Asks the bloc for subjects of the selected session + day
  void _loadSubjects() {
    context.read<MarkAttendanceBloc>().add(
      MarkAttendanceSubjectsRequested(
        sessionId: _selectedSessionId,
        dayId: _selectedDayId,
      ),
    );
  }

  // Opens date picker (today back to allowed backdated days)
  Future<void> _pickDate(List<DayModel> days) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: today.subtract(Duration(days: _backdatedDays)),
      lastDate: today,
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _selectedDayId = _dayIdFor(picked, days);
      _resetSubject();
      _errors.remove('date');
    });
    _loadSubjects();
  }

  // Finds dayId for a date (case-insensitive, like the web)
  int? _dayIdFor(DateTime date, List<DayModel> days) {
    const names = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final name = names[date.weekday - 1];
    for (final d in days) {
      if (d.day.toLowerCase() == name || d.shortName.toLowerCase() == name) {
        return d.id;
      }
    }
    return null;
  }

  // Default status = the one marked isDefault
  int? _defaultStatusId(List<AttendanceStatusModel> statuses) {
    for (final s in statuses) {
      if (s.isDefault) return s.id;
    }
    return null;
  }

  // Chosen topic, or the topic of the already marked lecture
  int? _effectiveTopic(MarkAttendanceState state) =>
      _selectedTopic ?? (state.markedTopicId == 0 ? null : state.markedTopicId);

  // Clears the subject and everything that depends on it
  void _resetSubject() {
    _selectedGroupIndex = null;
    _selectedTopic = null;
    _selectedStudents.clear();
    _studentStatuses.clear();
  }

  bool _validate(MarkAttendanceState state) {
    final errors = <String, String>{};
    if (_selectedSessionId == null) {
      errors['session'] = 'Please select attendance session';
    }
    if (_selectedDate == null) {
      errors['date'] = 'Please select attendance date';
    }
    if (_selectedClassType == null) {
      errors['classType'] = 'Please select lecture type';
    }
    if (_selectedGroupIndex == null) {
      errors['subject'] = 'Please select subject';
    } else if (state.topics.isEmpty) {
      errors['topic'] =
          'No topics available for this subject. Please add topics first.';
    } else if (_effectiveTopic(state) == null) {
      errors['topic'] = 'Please select a topic';
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });
    return errors.isEmpty;
  }

  void _onConfirm() {
    final bloc = context.read<MarkAttendanceBloc>();
    final state = bloc.state;
    if (state.submitting || !_validate(state)) return;

    if (_selectedStudents.isEmpty) {
      _snack(
        state.markedStatuses.isNotEmpty
            ? 'Attendance for all selected students has already been marked'
            : 'Please select at least one student',
      );
      return;
    }

    // Status of every selected student (own status or the default one)
    final defaultId = _selectedStatusId ?? _defaultStatusId(state.statuses);
    final studentStatuses = <int, int>{};
    for (final id in _selectedStudents) {
      final status = _studentStatuses[id] ?? defaultId;
      if (status == null) {
        _snack('Please select a status');
        return;
      }
      studentStatuses[id] = status;
    }

    // Keep the result for the popup shown after a successful submit
    _summary = _buildSummary(state, studentStatuses);

    bloc.add(
      MarkAttendanceSubmitRequested(
        group: state.groups[_selectedGroupIndex!],
        sessionId: _selectedSessionId!,
        date: _formatDate(_selectedDate!),
        lectureType: _selectedClassType!,
        topicId: _effectiveTopic(state)!,
        studentStatuses: studentStatuses,
      ),
    );
  }

  // Opens the QR screen with the same form values (students scan to get the default status)
  Future<void> _onGenerateQr() async {
    final state = context.read<MarkAttendanceBloc>().state;
    if (state.submitting || !_validate(state)) return;

    final defaultId = _selectedStatusId ?? _defaultStatusId(state.statuses);
    if (defaultId == null) {
      _snack('Please select a status');
      return;
    }

    final group = state.groups[_selectedGroupIndex!];
    final sessionId = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => QrDisplayScreen(
          sessionId: _selectedSessionId!,
          date: _formatDate(_selectedDate!),
          lectureType: _selectedClassType!,
          defaultStatusId: defaultId,
          topicId: _effectiveTopic(state)!,
                    subjectName: group.divisions.first.subjectName,
          slotTime:
              '${group.divisions.first.slotName} '
              '(${group.divisions.first.fromTime} to ${group.divisions.first.toTime})',
          divisions: [
            for (final d in group.divisions)
              {
                'subjectTeacherId': d.subjectTeacherId,
                'sectionId': d.sectionId,
                'attendanceSlotId': d.slotId,
              },
          ],
        ),
      ),
    );
    // null means the QR was stopped, nothing to close later
    _activeQrId = sessionId;
  }

  void _onCancel() {
    setState(() {
      _selectedSessionId = null;
      _selectedDate = null;
      _selectedDayId = null;
      _selectedClassType = null;
      _selectedStatusId = null;
      _resetSubject();
      _errors.clear();
    });
    _loadSubjects(); // clears subjects, students and topics
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(AppTheme.showThemedSnackBar(context, message));
  }

  // ---------- Result popup ----------

  // Count of ALL marked students (old + just confirmed), by status name
  Map<String, int> _buildSummary(
    MarkAttendanceState state,
    Map<int, int> newStatuses,
  ) {
    final statusNames = {for (final s in state.statuses) s.id: s.name};
    final result = <String, int>{};
    for (final student in state.students) {
      final statusId =
          newStatuses[student.id] ?? state.markedStatuses[student.id];
      if (statusId == null) continue;
      final name = statusNames[statusId] ?? 'Other';
      result[name] = (result[name] ?? 0) + 1;
    }
    return result;
  }

  void _showSummaryDialog() {
    if (_summary.isEmpty) return;

    // Count of a status by name (0 if none)
    int countOf(String name) => _summary.entries
        .where((e) => e.key.toLowerCase() == name)
        .fold<int>(0, (a, e) => a + e.value);

    // Any other status (e.g. Late), shown only if used
    final others = _summary.entries.where((e) {
      final n = e.key.toLowerCase();
      return n != 'present' && n != 'absent';
    });
    final total = _summary.values.fold<int>(0, (a, b) => a + b);

    AppDialog.show(
      context,
      title: 'Attendance Marked',
      message: '$total student(s) marked',
      stats: [
        AppDialogStat(
          label: 'Present',
          count: countOf('present'),
          color: _green,
          icon: Icons.check_circle_outline,
        ),
        AppDialogStat(
          label: 'Absent',
          count: countOf('absent'),
          color: _red,
          icon: Icons.cancel_outlined,
        ),
        for (final e in others)
          AppDialogStat(
            label: e.key,
            count: e.value,
            color: _primary,
            icon: Icons.info_outline,
          ),
      ],
    );
  }

  // ---------- Small UI helpers ----------

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}