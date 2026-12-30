import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/widgets/app_form_fields.dart';

import '../Bloc/broadcast_form_bloc.dart';
import '../Bloc/broadcast_form_event.dart';
import '../Bloc/broadcast_form_state.dart';
import '../model/broadcast_format.dart';
import '../model/broadcast_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);

const int _maxTitleLength = 255;
const int _maxFileBytes = 20 * 1024 * 1024;
const List<String> _allowedExt = [
  'pdf',
  'doc',
  'docx',
  'xls',
  'xlsx',
  'ppt',
  'pptx',
  'jpg',
  'jpeg',
  'png',
];

/// Faculty: create a broadcast. Pops with `true` after a successful create.
class BroadcastFormScreen extends StatefulWidget {
  const BroadcastFormScreen({super.key});

  @override
  State<BroadcastFormScreen> createState() => _BroadcastFormScreenState();
}

class _BroadcastFormScreenState extends State<BroadcastFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();

  final BroadcastFormBloc _bloc = BroadcastFormBloc();

  int? _courseIndex;
  DateTime? _validTill;
  String? _courseError;
  String? _validTillError;

  File? _file;
  String? _fileName;
  int _fileSize = 0;
  String? _fileError;

  @override
  void initState() {
    super.initState();
    _bloc.add(const LoadBroadcastCourses());
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    _bloc.close();
    super.dispose();
  }

  // ---------- validation ----------

  String? _validateText(String value, String name, {int? maxLength}) {
    if (value.isEmpty) return '$name is required.';
    if (value.trim().isEmpty) return '$name cannot contain only spaces.';
    if (!RegExp(r'[a-zA-Z]').hasMatch(value)) {
      return '$name must contain at least one letter.';
    }
    if (maxLength != null && value.trim().length > maxLength) {
      return '$name must be at most $maxLength characters.';
    }
    return null;
  }

  // ---------- pickers ----------

  Future<void> _pickValidTill() async {
    setState(() => _validTillError = null);

    final now = DateTime.now();
    var initial = _validTill ?? now.add(const Duration(hours: 1));
    if (initial.isBefore(now)) initial = now;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _validTill = picked;
      _validTillError =
          picked.isAfter(DateTime.now())
              ? null
              : 'Valid till must be in the future.';
    });
  }

  Future<void> _pickFile() async {
    setState(() => _fileError = null);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExt,
    );
    if (result == null || result.files.single.path == null) return;

    final picked = result.files.single;
    final ext = (picked.extension ?? '').toLowerCase();

    if (picked.size > _maxFileBytes) {
      setState(() => _fileError = 'File size should not exceed 20 MB.');
      return;
    }
    if (!_allowedExt.contains(ext)) {
      setState(
        () =>
            _fileError =
                'Only PDF, Word, Excel, PowerPoint and image files are allowed.',
      );
      return;
    }
    setState(() {
      _file = File(picked.path!);
      _fileName = picked.name;
      _fileSize = picked.size;
      _fileError = null;
    });
  }

  void _clearFile() {
    setState(() {
      _file = null;
      _fileName = null;
      _fileSize = 0;
      _fileError = null;
    });
  }

  // ---------- submit ----------

  void _submit(BroadcastFormReady state) {
    if (state.submitting) return;

    final formOk = _formKey.currentState?.validate() ?? false;

    String? courseError;
    String? validTillError;
    if (_courseIndex == null) courseError = 'Course is required.';
    if (_validTill == null) {
      validTillError = 'Valid till is required.';
    } else if (!_validTill!.isAfter(DateTime.now())) {
      validTillError = 'Valid till must be in the future.';
    }

    setState(() {
      _courseError = courseError;
      _validTillError = validTillError;
    });
    if (!formOk || courseError != null || validTillError != null) return;

    _bloc.add(
      SubmitBroadcast(
        course: state.courses[_courseIndex!],
        title: _title.text,
        message: _message.text,
        validTill: _validTill!,
        attachment: _file,
      ),
    );
  }

  // ---------- UI ----------

  InputDecoration _decoration(String label, {String? hint}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      label: RichText(
        text: TextSpan(
          children: [
            TextSpan(text: label, style: const TextStyle(color: _muted)),
            const TextSpan(text: ' *', style: TextStyle(color: _red)),
          ],
        ),
      ),
      hintText: hint,
      alignLabelWithHint: true,
      errorMaxLines: 2,
      errorStyle: const TextStyle(color: _red),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(_border),
      enabledBorder: border(_border),
      focusedBorder: border(_primary),
      errorBorder: border(_border),
      focusedErrorBorder: border(_primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _ink,
        title: const Text(
          'Create Broadcast',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<BroadcastFormBloc, BroadcastFormState>(
          bloc: _bloc,
          listener: (context, state) {
            if (state is BroadcastFormSaved) {
              Navigator.pop(context, true);
            } else if (state is BroadcastFormReady && state.error != null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      state.error!.replaceFirst('Exception: ', ''),
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: _red,
                  ),
                );
            }
          },
          builder: (context, state) {
            if (state is BroadcastFormLoadFailed) return _loadFailed(state);
            if (state is BroadcastFormReady) return _form(state);
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  Widget _loadFailed(BroadcastFormLoadFailed state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 40, color: _red),
            const SizedBox(height: 12),
            Text(
              state.message.replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: _muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _bloc.add(const LoadBroadcastCourses()),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(BroadcastFormReady state) {
    if (state.courses.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No courses are allotted to you, so you cannot create a broadcast.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: _muted),
          ),
        ),
      );
    }

    final selected = _courseIndex == null ? null : state.courses[_courseIndex!];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          // ---------------- Send to ----------------
          _card(
            title: 'Send to',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppDropdown<int>(
                  label: 'Course',
                  hint: 'Select Course',
                  value: _courseIndex,
                  errorText: _courseError,
                  enabled: !state.submitting,
                  items: [
                    for (var i = 0; i < state.courses.length; i++)
                      AppDropdownItem<int>(
                        value: i,
                        label: state.courses[i].label,
                      ),
                  ],
                  onChanged:
                      (v) => setState(() {
                        _courseIndex = v;
                        _courseError = null;
                      }),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _infoChip(Icons.school_outlined, selected.programmeName),
                      _infoChip(Icons.menu_book_outlined, selected.courseName),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'All students of this programme and course will see this broadcast.',
                    style: TextStyle(fontSize: 12.5, color: _muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------------- Broadcast details ----------------
          _card(
            title: 'Broadcast details',
            child: Column(
              children: [
                Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(
                      context,
                    ).colorScheme.copyWith(error: _border),
                  ),
                  child: TextFormField(
                    controller: _title,
                    enabled: !state.submitting,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: _decoration('Title', hint: 'Enter title'),
                    validator:
                        (v) => _validateText(
                          v ?? '',
                          'Title',
                          maxLength: _maxTitleLength,
                        ),
                  ),
                ),
                const SizedBox(height: 14),
                Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(
                      context,
                    ).colorScheme.copyWith(error: _border),
                  ),
                  child: TextFormField(
                    controller: _message,
                    enabled: !state.submitting,
                    minLines: 4,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: _decoration('Message', hint: 'Enter message'),
                    validator: (v) => _validateText(v ?? '', 'Message'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------------- Attachment ----------------
          _card(
            title: 'Attachment (optional)',
            child: _attachmentSection(state.submitting),
          ),
          const SizedBox(height: 14),

          // ---------------- Validity ----------------
          _card(
            title: 'Validity',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppPickerField(
                  label: 'Valid till',
                  hint: 'Select date & time',
                  text:
                      _validTill == null
                          ? null
                          : formatBroadcastDateTime(_validTill!),
                  errorText: _validTillError,
                  enabled: !state.submitting,
                  onTap: _pickValidTill,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Quick select',
                  style: TextStyle(fontSize: 12.5, color: _muted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _quickChip('Today', 0, !state.submitting),
                    _quickChip('Tomorrow', 1, !state.submitting),
                    _quickChip('3 days', 3, !state.submitting),
                    _quickChip('1 week', 7, !state.submitting),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'The broadcast is visible to students immediately and '
                  'disappears automatically after this date and time.',
                  style: TextStyle(fontSize: 12.5, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------------- Preview ----------------
          _preview(selected),
          const SizedBox(height: 20),

          // ---------------- Buttons ----------------
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      state.submitting ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: _border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: state.submitting ? null : () => _submit(state),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child:
                      state.submitting
                          ? const SizedBox(
                            height: 18,
                            width: 18,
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
  }

  // ---------- attachment section ----------

  Widget _attachmentSection(bool submitting) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_file == null)
          OutlinedButton.icon(
            onPressed: submitting ? null : _pickFile,
            icon: const Icon(Icons.attach_file_rounded, size: 18),
            label: const Text('Choose file'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primary,
              side: const BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EDFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.insert_drive_file_outlined, color: _primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _fileName ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: _ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        broadcastFileSize(_fileSize),
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close_rounded, size: 20, color: _muted),
                  onPressed: submitting ? null : _clearFile,
                ),
              ],
            ),
          ),
        if (_fileError != null) ...[
          const SizedBox(height: 6),
          Text(_fileError!, style: const TextStyle(fontSize: 12, color: _red)),
        ],
        const SizedBox(height: 8),
        const Text(
          'PDF, Word, Excel, PowerPoint or image (JPG, PNG). Max 20 MB.',
          style: TextStyle(fontSize: 12.5, color: _muted),
        ),
      ],
    );
  }

  // ---------- quick validity / preview helpers ----------

  /// Quick options end at 11:59 PM of that day.
  DateTime _endOfDay(int plusDays) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + plusDays, 23, 59);
  }

  Widget _quickChip(String label, int plusDays, bool enabled) {
    final target = _endOfDay(plusDays);
    final selected = _validTill != null && _validTill == target;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: _primary,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? _primary : _border),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : _ink,
      ),
      onSelected:
          enabled
              ? (_) => setState(() {
                _validTill = target;
                _validTillError = null;
              })
              : null,
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EDFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _primary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: _ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Live preview of how the broadcast will look to students.
  Widget _preview(BroadcastCourse? course) {
    return _card(
      title: 'Preview',
      child: ListenableBuilder(
        listenable: Listenable.merge([_title, _message]),
        builder: (context, _) {
          final title = _title.text.trim();
          final message = _message.text.trim();
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _page,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'Your title appears here' : title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: title.isEmpty ? _muted : _ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message.isEmpty ? 'Your message appears here' : message,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: _muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (course != null)
                      _infoChip(Icons.menu_book_outlined, course.courseName),
                    if (_fileName != null)
                      _infoChip(Icons.attach_file_rounded, _fileName!),
                    if (_validTill != null)
                      _infoChip(
                        Icons.schedule_rounded,
                        'Valid till ${formatBroadcastDateTime(_validTill!)}',
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}