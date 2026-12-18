import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Features/Faculty/E-learning Workarea/model/workarea_subject_model.dart';
import 'package:erp_app/Features/Faculty/Syllabus Upload/model/create_syllabus_model.dart';

import '../Bloc/discussion_topic_bloc.dart';
import '../Bloc/discussion_topic_event.dart';
import '../Bloc/discussion_topic_state.dart';
import '../model/discussion_model.dart';
import 'discussion_thread_screen.dart';

const _brand = Color(0xFF7B61FF);
const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _line = Color(0xFFE8ECF2);
const _green = Color(0xFF16855B);
const _red = Color(0xFFDC2626);
const _amber = Color(0xFFB7791F);

class DiscussionTopicScreen extends StatelessWidget {
  const DiscussionTopicScreen({super.key, required this.subject});

  final WorkAreaSubject subject;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          DiscussionTopicBloc(subject: subject)..add(const LoadForum()),
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          foregroundColor: _ink,
          title: const Text(
            'Discussion Forum',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          child: BlocBuilder<DiscussionTopicBloc, DiscussionTopicState>(
            builder: (context, state) => _Body(subject: subject, state: state),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.subject, required this.state});

  final WorkAreaSubject subject;
  final DiscussionTopicState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscussionTopicBloc>();

    return RefreshIndicator(
      onRefresh: () async => bloc.add(const LoadForum()),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _SubjectBanner(subject: subject, state: state),
          const SizedBox(height: 14),
          if (state.units.isNotEmpty) ...[
            _UnitSelector(state: state),
            const SizedBox(height: 18),
          ],
          ..._content(context, state, bloc),
        ],
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    DiscussionTopicState state,
    DiscussionTopicBloc bloc,
  ) {
    if (state.loading || (state.topicsLoading && state.topics.isEmpty)) {
      return List.generate(
        4,
        (_) => Container(
          height: 78,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFE9EDF5),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
    }

    if (state.error != null) {
      return [
        _Message(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load the forum',
          text: state.error!.replaceFirst('Exception: ', ''),
          action: TextButton(
            onPressed: () => bloc.add(const LoadForum()),
            child: const Text('Try again'),
          ),
        ),
      ];
    }

    if (state.units.isEmpty) {
      return [
        const _Message(
          icon: Icons.menu_book_outlined,
          title: 'No units yet',
          text: 'Add units and topics to this subject to start discussions.',
        ),
      ];
    }

    if (state.topics.isEmpty) {
      return [
        const _Message(
          icon: Icons.forum_outlined,
          title: 'No topics in this unit',
          text: 'Pick another unit or add topics in the syllabus.',
        ),
      ];
    }

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
        child: Text(
          '${state.topics.length} topics',
          style: const TextStyle(
            color: _muted,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      for (var i = 0; i < state.topics.length; i++)
        _TopicCard(
          subject: subject,
          index: i + 1,
          topic: state.topics[i],
          thread: state.threads
              .where((t) => t.syllabusTopicId == state.topics[i].id)
              .firstOrNull,
        ),
    ];
  }
}

class _SubjectBanner extends StatelessWidget {
  const _SubjectBanner({required this.subject, required this.state});

  final WorkAreaSubject subject;
  final DiscussionTopicState state;

  @override
  Widget build(BuildContext context) {
    // Counts are for the topics of the selected unit.
    final ids = state.threads.map((t) => t.syllabusTopicId).toSet();
    final started = state.topics.where((t) => ids.contains(t.id)).length;
    final pending = state.topics.length - started;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EEFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFC6FF), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A7B61FF),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _brand,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.forum_outlined, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.subjectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subject.courseName,
                      style: const TextStyle(color: _muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (state.topics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                _CountPill(label: '$started Open', color: _green),
                const SizedBox(width: 8),
                _CountPill(label: '$pending Pending', color: _amber),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _UnitSelector extends StatelessWidget {
  const _UnitSelector({required this.state});

  final DiscussionTopicState state;

  @override
  Widget build(BuildContext context) {
    final unit = state.units.firstWhere(
      (u) => u.id == state.unitId,
      orElse: () => state.units.first,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final bloc = context.read<DiscussionTopicBloc>();
          final picked = await showModalBottomSheet<int>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (_) =>
                _UnitSheet(units: state.units, selectedId: unit.id),
          );
          if (picked != null && picked != state.unitId) {
            bloc.add(SelectUnit(picked));
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              _UnitBadge(number: unit.unitNo, selected: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Unit',
                      style: TextStyle(color: _muted, fontSize: 11.5),
                    ),
                    Text(
                      unit.unitName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.unfold_more_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitBadge extends StatelessWidget {
  const _UnitBadge({required this.number, required this.selected});

  final String number;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? _brand : const Color(0xFFF1F3F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        number.isEmpty ? '-' : _cleanNumber(number),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: selected ? Colors.white : _muted,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _UnitSheet extends StatefulWidget {
  const _UnitSheet({required this.units, required this.selectedId});

  final List<SyllabusUnit> units;
  final int selectedId;

  @override
  State<_UnitSheet> createState() => _UnitSheetState();
}

class _UnitSheetState extends State<_UnitSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final units = widget.units
        .where((u) =>
            q.isEmpty ||
            u.unitName.toLowerCase().contains(q) ||
            u.unitNo.toLowerCase().contains(q))
        .toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select unit',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search units',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: const Color(0xFFF6F7FB),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: units.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching units',
                        style: TextStyle(color: _muted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                      itemCount: units.length,
                      itemBuilder: (_, i) {
                        final unit = units[i];
                        final selected = unit.id == widget.selectedId;
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: _UnitBadge(
                            number: unit.unitNo,
                            selected: selected,
                          ),
                          title: Text(
                            unit.unitName,
                            style: TextStyle(
                              color: _ink,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          trailing: selected
                              ? const Icon(Icons.check_circle_rounded,
                                  color: _brand)
                              : null,
                          onTap: () => Navigator.pop(context, unit.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
    const _TopicCard({
    required this.subject,
    required this.index,
    required this.topic,
    required this.thread,
  });

  final WorkAreaSubject subject;
  final int index;
  final SyllabusTopic topic;
  final DiscussionTopic? thread;

  @override
  Widget build(BuildContext context) {
    final started = thread != null;
    final color = started ? _green : _amber;
    final label = started ? 'Open' : 'Pending';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!started) {
              _openCreateSheet(context, topic);
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DiscussionThreadScreen(
                  subject: subject,
                  thread: thread!,
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _cardDecoration(),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    topic.topicNumber.isNotEmpty ? _cleanNumber(topic.topicNumber) : '$index',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.topicName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        thread?.title ?? 'Tap to start a discussion',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _brand, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, height: 1.4),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D172033),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    );

String _cleanNumber(String value) {
  final n = double.tryParse(value.trim());
  if (n == null) return value.trim();
  return n == n.truncateToDouble() ? n.toInt().toString() : value.trim();
}

void _openCreateSheet(BuildContext context, SyllabusTopic topic) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => BlocProvider.value(
      value: context.read<DiscussionTopicBloc>(),
      child: _CreateThreadSheet(topic: topic),
    ),
  );
}

class _CreateThreadSheet extends StatefulWidget {
  const _CreateThreadSheet({required this.topic});

  final SyllabusTopic topic;

  @override
  State<_CreateThreadSheet> createState() => _CreateThreadSheetState();
}

class _CreateThreadSheetState extends State<_CreateThreadSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  // Same rules as the web screen.
  String? _validate(String? value, String name, {bool isTitle = false}) {
    final text = value ?? '';
    if (text.trim().isEmpty) return '$name is required.';
    if (isTitle && RegExp(r'^\d+$').hasMatch(text)) {
      return '$name cannot contain only numbers.';
    }
    if (RegExp(r'^[^A-Za-z0-9]+$').hasMatch(text)) {
      return '$name cannot contain only special characters.';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<DiscussionTopicBloc>().add(CreateThread(
          topicId: widget.topic.id,
          title: _title.text,
          message: _message.text,
        ));
  }

  InputDecoration _field(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: const Color(0xFFF6F7FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _brand, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DiscussionTopicBloc, DiscussionTopicState>(
      listenWhen: (a, b) => a.createdCount != b.createdCount,
      listener: (context, state) => Navigator.pop(context),
      builder: (context, state) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _brand.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.forum_outlined, color: _brand),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'New discussion',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.topic.topicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => _validate(v, 'Title', isTitle: true),
                decoration: _field('Title', Icons.title_rounded),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _message,
                maxLength: 2000,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => _validate(v, 'Message'),
                decoration: _field('Message', Icons.notes_rounded),
              ),
              if (state.saveError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    state.saveError!.replaceFirst('Exception: ', ''),
                    style: const TextStyle(color: _red),
                  ),
                ),
              const SizedBox(height: 4),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: state.saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: _brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: state.saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(state.saving ? 'Posting...' : 'Start discussion'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}