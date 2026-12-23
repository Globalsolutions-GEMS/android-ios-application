import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/widgets/app_form_fields.dart';

import '../Bloc/broadcast_form_bloc.dart';
import '../Bloc/broadcast_form_event.dart';
import '../Bloc/broadcast_form_state.dart';
import '../model/broadcast_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);

const int _maxTitleLength = 255;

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

  // ---------- picker ----------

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
                  const SizedBox(height: 10),
                  Text(
                    'Programme: ${selected.programmeName}',
                    style: const TextStyle(fontSize: 12.5, color: _muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                const SizedBox(height: 10),
                const Text(
                  'The broadcast is visible to students immediately and '
                  'disappears automatically after this date and time.',
                  style: TextStyle(fontSize: 12.5, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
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
