import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';

import 'package:erp_app/Features/Faculty/E-learning Workarea/model/workarea_subject_model.dart';

import '../Bloc/discussion_thread_bloc.dart';
import '../Bloc/discussion_thread_event.dart';
import '../Bloc/discussion_thread_state.dart';
import '../model/discussion_model.dart';

const _brand = Color(0xFF7B61FF);
const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _line = Color(0xFFE8ECF2);
const _red = Color(0xFFDC2626);
const _maxFileBytes = 10 * 1024 * 1024;

class DiscussionThreadScreen extends StatelessWidget {
  const DiscussionThreadScreen({
    super.key,
    required this.subject,
    required this.thread,
  });

  final WorkAreaSubject subject;
  final DiscussionTopic thread;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DiscussionThreadBloc(subject: subject, thread: thread)
        ..add(const LoadThread()),
      child: _ThreadView(thread: thread),
    );
  }
}

class _ThreadView extends StatefulWidget {
  const _ThreadView({required this.thread});

  final DiscussionTopic thread;

  @override
  State<_ThreadView> createState() => _ThreadViewState();
}

class _ThreadViewState extends State<_ThreadView> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _mentioned = <int, String>{};
  List<File> _files = [];
  DiscussionPost? _replyTo;
  String? _query; // text after '@', null when not mentioning

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---- composer helpers -------------------------------------------------

  void _onChanged(String value) {
    final cursor = _text.selection.baseOffset;
    if (cursor < 0 || cursor > value.length) return;
    final before = value.substring(0, cursor);
    final at = before.lastIndexOf('@');
    if (at == -1) {
      setState(() => _query = null);
      return;
    }
    final q = before.substring(at + 1);
    setState(() => _query = q.contains(' ') || q.contains('\n') ? null : q);
  }

  void _pickMention(MentionStudent s) {
    final cursor = _text.selection.baseOffset;
    final before = _text.text.substring(0, cursor);
    final at = before.lastIndexOf('@');
    final insert = '@${s.name} ';
    _text.value = TextEditingValue(
      text: before.substring(0, at) + insert + _text.text.substring(cursor),
      selection: TextSelection.collapsed(offset: at + insert.length),
    );
    _mentioned[s.id] = s.name;
    setState(() => _query = null);
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'docx', 'jpg', 'jpeg', 'png'],
    );
    if (result == null) return;
    final valid = <File>[];
    final tooBig = <String>[];
    for (final f in result.files) {
      if (f.path == null) continue;
      f.size > _maxFileBytes ? tooBig.add(f.name) : valid.add(File(f.path!));
    }
    if (tooBig.isNotEmpty && mounted) {
      _snack('Over 10 MB, not added: ${tooBig.join(', ')}');
    }
    setState(() => _files = [..._files, ...valid]);
  }

  // Same rules as the web screen.
  String? _validate(String text) {
    if (text.trim().isEmpty) return 'Message is required.';
    if (RegExp(r'^[^A-Za-z0-9]+$').hasMatch(text)) {
      return 'Message cannot contain only special characters.';
    }
    if (text.length > 2000) return 'Message cannot exceed 2000 characters.';
    return null;
  }

  void _send() {
    final text = _text.text;
    final error = _validate(text);
    if (error != null) {
      _snack(error);
      return;
    }
    // Drop mentions whose @name was deleted from the text.
    final ids = _mentioned.entries
        .where((e) => text.contains('@${e.value}'))
        .map((e) => e.key)
        .toList();
    context.read<DiscussionThreadBloc>().add(SendReply(
          message: text,
          files: _files,
          mentionIds: ids,
          parentPostId: _replyTo?.id,
        ));
  }

  void _afterSent() {
    _text.clear();
    setState(() {
      _files = [];
      _replyTo = null;
      _query = null;
    });
    _mentioned.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  // ---- build ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DiscussionThreadBloc>();

    return MultiBlocListener(
      listeners: [
        BlocListener<DiscussionThreadBloc, DiscussionThreadState>(
          listenWhen: (a, b) => a.noticeId != b.noticeId,
          listener: (_, s) => _snack(s.notice ?? ''),
        ),
        BlocListener<DiscussionThreadBloc, DiscussionThreadState>(
          listenWhen: (a, b) => a.sentCount != b.sentCount,
          listener: (_, __) => _afterSent(),
        ),
        BlocListener<DiscussionThreadBloc, DiscussionThreadState>(
          listenWhen: (a, b) => a.openId != b.openId,
          listener: (_, s) => OpenFilex.open(s.openPath!),
        ),
      ],
      child: BlocBuilder<DiscussionThreadBloc, DiscussionThreadState>(
        builder: (context, state) => Scaffold(
          backgroundColor: const Color(0xFFF6F7FB),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            foregroundColor: _ink,
            title: Text(
              widget.thread.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            actions: [
              if (!state.isClosed && !state.loading)
                PopupMenuButton<String>(
                  onSelected: (_) async {
                    final ok = await _confirm(
                      'Close discussion?',
                      'Nobody will be able to reply or delete messages after this.',
                      'Close',
                    );
                    if (ok) bloc.add(const CloseThread());
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'close', child: Text('Close discussion')),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _content(state, bloc)),
                state.isClosed ? _closedBar() : _composer(state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(DiscussionThreadState state, DiscussionThreadBloc bloc) {
    if (state.loading) return const Center(child: CircularProgressIndicator());
    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!, style: const TextStyle(color: _muted)),
            TextButton(
              onPressed: () => bloc.add(const LoadThread()),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (state.posts.isEmpty) {
      return const Center(
        child: Text('No messages yet', style: TextStyle(color: _muted)),
      );
    }

    final root = state.posts.first;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: [
        _rootCard(root, state),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 12),
          child: Text(
            root.replies.isEmpty
                ? 'No replies yet'
                : '${root.replyCount} replies',
            style: const TextStyle(
              color: _muted,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
        ..._replyTiles(root.replies, 1, state),
      ],
    );
  }

  Widget _rootCard(DiscussionPost post, DiscussionThreadState state) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EEFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFC6FF), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(name: post.authorName, filled: true),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _fmt(post.createdAt),
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (state.isClosed)
                const Icon(Icons.lock_outline_rounded, color: _red, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post.message,
            style: const TextStyle(color: _ink, height: 1.45, fontSize: 14.5),
          ),
          _attachments(post.attachments),
        ],
      ),
    );
  }

  List<Widget> _replyTiles(
    List<DiscussionPost> replies,
    int level,
    DiscussionThreadState state,
  ) {
    final bloc = context.read<DiscussionThreadBloc>();
    final tiles = <Widget>[];
    for (final reply in replies) {
      final own = reply.createdById == state.userId;
      final canDelete = own && !state.isClosed && reply.replies.isEmpty;
      final canReply = level == 1 && !state.isClosed;

      tiles.add(
        Padding(
          padding: EdgeInsets.only(left: (level - 1) * 28.0, bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(name: reply.authorName, filled: own),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            reply.authorName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _fmt(reply.createdAt),
                          style: const TextStyle(color: _muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: own ? const Color(0xFFF1EEFF) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: own ? const Color(0xFFCFC6FF) : _line,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reply.message,
                            style: const TextStyle(
                              color: _ink,
                              height: 1.4,
                              fontSize: 14,
                            ),
                          ),
                          _attachments(reply.attachments),
                        ],
                      ),
                    ),
                    if (canReply || canDelete)
                      Row(
                        children: [
                          if (canReply)
                            _LinkButton(
                              label: 'Reply',
                              onTap: () => setState(() => _replyTo = reply),
                            ),
                          if (canDelete)
                            _LinkButton(
                              label: 'Delete',
                              color: _red,
                              onTap: () async {
                                final ok = await _confirm(
                                  'Delete message?',
                                  'This cannot be undone.',
                                  'Delete',
                                );
                                if (ok) bloc.add(DeletePost(reply.id));
                              },
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      tiles.addAll(_replyTiles(reply.replies, level + 1, state));
    }
    return tiles;
  }

  Widget _attachments(List<String> paths) {
    if (paths.isEmpty) return const SizedBox.shrink();
    final bloc = context.read<DiscussionThreadBloc>();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final path in paths)
            ActionChip(
              avatar: const Icon(Icons.attach_file_rounded, size: 16),
              label: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  path.split(RegExp(r'[\\/]')).last,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              onPressed: () => bloc.add(DownloadAttachment(path)),
            ),
        ],
      ),
    );
  }

  Widget _closedBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: _muted),
          SizedBox(width: 8),
          Text('This discussion is closed',
              style: TextStyle(color: _muted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _composer(DiscussionThreadState state) {
    final q = _query?.toLowerCase();
    final suggestions = q == null
        ? <MentionStudent>[]
        : state.students
            .where((s) => s.name.toLowerCase().contains(q))
            .take(5)
            .toList();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (suggestions.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _line)),
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final s in suggestions)
                    ListTile(
                      dense: true,
                      leading: _Avatar(name: s.name, filled: false, size: 30),
                      title: Text(s.name),
                      subtitle: Text(s.email),
                      onTap: () => _pickMention(s),
                    ),
                ],
              ),
            ),
          if (_replyTo != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1EEFF),
                borderRadius: BorderRadius.circular(12),
                border: const Border(left: BorderSide(color: _brand, width: 3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Replying to ${_replyTo!.authorName}: ${_replyTo!.message}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 12.5),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _replyTo = null),
                  ),
                ],
              ),
            ),
          if (_files.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                children: [
                  for (var i = 0; i < _files.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            _files[i].path.split(RegExp(r'[\\/]')).last,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        onDeleted: () => setState(() => _files.removeAt(i)),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: state.sending ? null : _pickFiles,
                  icon: const Icon(Icons.attach_file_rounded, color: _muted),
                ),
                Expanded(
                  child: TextField(
                    controller: _text,
                    onChanged: _onChanged,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: _replyTo == null
                          ? 'Write a reply, @ to mention'
                          : 'Write your reply...',
                      counterText: '',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: FilledButton(
                    onPressed: state.sending ? null : _send,
                    style: FilledButton.styleFrom(
                      backgroundColor: _brand,
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: state.sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.filled, this.size = 38});

  final String name;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? _brand : _brand.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: TextStyle(
          color: filled ? Colors.white : _brand,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.label,
    required this.onTap,
    this.color = _brand,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.only(right: 14),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

String _fmt(DateTime? d) {
  if (d == null) return '';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]}, $hour:$minute ${d.hour >= 12 ? 'PM' : 'AM'}';
}