import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/theme/app_theme.dart';
import 'package:erp_app/Features/Faculty/Assignment/services/assignment_file_service.dart';

import '../Bloc/student_assignment_submit_bloc.dart';
import '../Bloc/student_assignment_submit_event.dart';
import '../Bloc/student_assignment_submit_state.dart';
import '../model/student_assignment_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);
const Color _green = Color(0xFF16A34A);
const int _maxBytes = 20 * 1024 * 1024;
const List<String> _allowed = ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'];

String _fmtDate(DateTime? d) => d == null
    ? '-'
    : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class StudentAssignmentSubmitScreen extends StatelessWidget {
  const StudentAssignmentSubmitScreen({
    super.key,
    required this.assignment,
    required this.subjectName,
    required this.courseName,
  });

  final StudentAssignment assignment;
  final String subjectName;
  final String courseName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentAssignmentSubmitBloc(),
      child: _SubmitView(assignment: assignment),
    );
  }
}

class _SubmitView extends StatefulWidget {
  const _SubmitView({required this.assignment});

  final StudentAssignment assignment;

  @override
  State<_SubmitView> createState() => _SubmitViewState();
}

class _SubmitViewState extends State<_SubmitView> {
  final _answer = TextEditingController();
  File? _file;
  String? _fileName;
  String? _answerError, _fileError;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

    void _toast(String message, {bool success = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: success ? _green : _red,
      ));
  }
  // Same rules as web
  String? _validateAnswer(String value, bool required) {
    if (required && value.isEmpty) {
      return 'Answer is required for online submission.';
    }
    if (value.isEmpty) return null;
    if (value.trim().isEmpty) return 'Only spaces are not allowed.';
    if (RegExp(r'^\d+$').hasMatch(value)) return 'Only numbers are not allowed.';
    if (RegExp(r'^[^a-zA-Z0-9\s]+$').hasMatch(value)) {
      return 'Only special characters are not allowed.';
    }
    return null;
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowed,
    );
    if (result == null || result.files.single.path == null) return;
    final picked = result.files.single;
    setState(() {
      if (picked.size > _maxBytes) {
        _file = null;
        _fileName = null;
        _fileError = 'File size must not exceed 20 MB.';
      } else {
        _file = File(picked.path!);
        _fileName = picked.name;
        _fileError = null;
      }
    });
  }

  void _submit() {
    final a = widget.assignment;
    final answer = _answer.text;
    setState(() {
      _answerError = _validateAnswer(answer, a.isOnline);
      _fileError = (a.isOnline && _file == null)
          ? 'Student Attachment is required for online submission.'
          : _fileError;
    });
    if (_answerError != null || _fileError != null) return;

    context.read<StudentAssignmentSubmitBloc>().add(
          SubmitStudentAssignment(assignment: a, answer: answer, file: _file),
        );
  }

  void _cancel() {
    setState(() {
      _answer.clear();
      _file = null;
      _fileName = null;
      _answerError = _fileError = null;
    });
  }

  Future<void> _downloadTeacherFile() async {
    final a = widget.assignment;
    try {
      await AssignmentFileService.downloadAndOpen(
        assignmentId: a.assignmentId,
        fileName: a.attachmentName ?? 'assignment',
      );
    } catch (error) {
      _toast('Failed to download attachment');
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assignment;
    return BlocConsumer<StudentAssignmentSubmitBloc,
        StudentAssignmentSubmitState>(
      listener: (context, state) {
        if (state is StudentAssignmentSubmitLoaded) {
          _toast('Assignment submitted successfully!', success: true);
          Navigator.of(context).pop(true);
        }
        if (state is StudentAssignmentSubmitFailed) _toast(state.message);
      },
      builder: (context, state) {
        final loading = state is StudentAssignmentSubmitLoading;
        return Scaffold(
          backgroundColor: _page,
          appBar: AppBar(
            title: const Text(
              'Submit Assignment',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            backgroundColor: Colors.white,
            foregroundColor: _ink,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            shape: const Border(bottom: BorderSide(color: _border)),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _card([
                _readOnly('Title', a.title),
                _readOnly('Description', a.description),
                Row(
                  children: [
                    Expanded(
                      child: _readOnly(
                        'Marks',
                        a.marks == a.marks.roundToDouble()
                            ? a.marks.toInt().toString()
                            : a.marks.toString(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _readOnly('Due Date', _fmtDate(a.dueDate))),
                  ],
                ),
                _readOnly('Submission Type', a.submission),
                if (a.attachmentName != null) _teacherFile(a.attachmentName!),
              ]),
              const SizedBox(height: 14),
              _card([
                _label('Answer', a.isOnline),
                TextField(
                  controller: _answer,
                  maxLines: 4,
                  onChanged: (v) => setState(
                    () => _answerError = _validateAnswer(v, false),
                  ),
                  decoration: _inputDecoration(
                    'Write your answer here...',
                    _answerError,
                  ),
                ),
                const SizedBox(height: 14),
                _label('Student Attachment', a.isOnline),
                _filePicker(),
              ]),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: loading ? null : _cancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _muted,
                        side: const BorderSide(color: _border),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: loading ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _label(String text, bool required) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            color: _ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          children: [
            if (required)
              const TextSpan(text: ' *', style: TextStyle(color: _red)),
          ],
        ),
      ),
    );
  }

  Widget _readOnly(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _teacherFile(String name) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Attachment',
            style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 4),
        InkWell(
          onTap: _downloadTeacherFile,
          child: Row(
            children: [
              const Icon(Icons.attach_file_rounded, size: 18, color: _primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint, String? error) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      errorText: error,
      isDense: true,
      enabledBorder: border(_primary, 1.5),
      focusedBorder: border(_primary, 2),
      errorBorder: border(_red, 1.5),
      focusedErrorBorder: border(_red, 2),
    );
  }

  Widget _filePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _pickFile,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _fileError == null ? _primary : _red,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.upload_file_rounded, color: _primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _fileName ?? 'Choose file (PDF, DOC, DOCX, PNG, JPG)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _fileName == null ? _muted : _ink,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (_fileName != null)
                  InkWell(
                    onTap: () => setState(() {
                      _file = null;
                      _fileName = null;
                    }),
                    child: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
          ),
        ),
        if (_fileError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _fileError!,
              style: const TextStyle(color: _red, fontSize: 12.5),
            ),
          ),
      ],
    );
  }
}
