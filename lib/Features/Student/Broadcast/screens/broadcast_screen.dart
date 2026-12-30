import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Bloc/broadcast_bloc.dart';
import '../Bloc/broadcast_event.dart';
import '../Bloc/broadcast_state.dart';
import '../model/broadcast_format.dart';
import '../model/broadcast_model.dart';
import 'broadcast_detail_screen.dart';

const Color _primary = Color(0xFF7656E8);
const Color _tint = Color(0xFFF1EDFF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);
const Color _green = Color(0xFF16A34A);
const Color _greenBg = Color(0xFFDCFCE7);
const Color _orange = Color(0xFFEA580C);
const Color _orangeBg = Color(0xFFFFF1E6);
const Color _greyBg = Color(0xFFF1F5F9);

/// Student: broadcast feed for own programme and course.
class StudentBroadcastScreen extends StatefulWidget {
  const StudentBroadcastScreen({super.key});

  @override
  State<StudentBroadcastScreen> createState() => _StudentBroadcastScreenState();
}

class _StudentBroadcastScreenState extends State<StudentBroadcastScreen> {
  final StudentBroadcastBloc _bloc = StudentBroadcastBloc();
  final TextEditingController _search = TextEditingController();
  Timer? _ticker;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _reload();
    // Re-check expiry / "time left" while the screen stays open.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _search.dispose();
    _bloc.close();
    super.dispose();
  }

  void _reload() => _bloc.add(const LoadStudentBroadcasts());

  void _open(StudentBroadcastItem b) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudentBroadcastDetailScreen(item: b)),
    );
  }

  TextStyle _style(double size, [Color color = _ink, FontWeight? weight]) =>
      TextStyle(fontSize: size, color: color, fontWeight: weight);

  BoxDecoration _box(Color color, double radius, {Color? border}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border == null ? null : Border.all(color: border),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _ink,
        title: Text('Broadcasts', style: _style(18, _ink, FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<StudentBroadcastBloc, StudentBroadcastState>(
          bloc: _bloc,
          builder: (context, state) {
            if (state is StudentBroadcastFailed) return _failed(state.message);
            if (state is StudentBroadcastLoaded) return _loaded(state.items);
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  // ---------- states ----------

  Widget _failed(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 40, color: _red),
            const SizedBox(height: 12),
            Text(
              message.replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: _style(14, _muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _reload, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: _tint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: _primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: _style(16, _ink, FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: _style(13, _muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loaded(List<StudentBroadcastItem> all) {
    // Expired ones (flag or date) are never shown.
    final active = all.where((b) => !b.expired).toList();
    if (active.isEmpty) {
      return _message(
        Icons.notifications_none_rounded,
        'No broadcasts right now',
        'Notices from your faculty will appear here.',
      );
    }

    final q = _query.trim().toLowerCase();
    final visible =
        q.isEmpty
            ? active
            : active
                .where(
                  (b) =>
                      b.title.toLowerCase().contains(q) ||
                      b.message.toLowerCase().contains(q),
                )
                .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search broadcasts',
              prefixIcon: const Icon(Icons.search_rounded, color: _muted),
              suffixIcon:
                  _query.isEmpty
                      ? null
                      : IconButton(
                        icon: const Icon(Icons.close_rounded, color: _muted),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: _searchBorder(_border),
              enabledBorder: _searchBorder(_border),
              focusedBorder: _searchBorder(_primary),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              visible.length == 1
                  ? '1 active broadcast'
                  : '${visible.length} active broadcasts',
              style: _style(12.5, _muted, FontWeight.w600),
            ),
          ),
        ),
        Expanded(
          child:
              visible.isEmpty
                  ? _message(
                    Icons.search_off_rounded,
                    'No matching broadcasts',
                    'Try a different word.',
                  )
                  : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _card(visible[i]),
                  ),
        ),
      ],
    );
  }

  OutlineInputBorder _searchBorder(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c),
  );

  // ---------- card ----------

  Widget _pill(String text, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: _box(bg, 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _style(11.5, fg, FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(String? name) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _tint, shape: BoxShape.circle),
      child: Text(
        broadcastInitials(name),
        style: _style(14, _primary, FontWeight.w800),
      ),
    );
  }

  Widget _card(StudentBroadcastItem b) {
    final faculty = (b.facultyName ?? '').trim();
    final soon = broadcastEndsSoon(b.validTill);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _box(Colors.white, 16, border: _border),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(b),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _avatar(faculty),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            faculty.isEmpty ? 'Faculty' : faculty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _style(13.5, _ink, FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.createdAt == null
                                ? 'Broadcast'
                                : 'Posted ${broadcastTimeAgo(b.createdAt!)}',
                            style: _style(12, _muted),
                          ),
                        ],
                      ),
                    ),
                    if (broadcastIsNew(b.createdAt))
                      _pill('NEW', _primary, Colors.white),
                  ],
                ),
                if (b.hasAttachment) ...[
                  const SizedBox(height: 10),
                  _pill(
                    b.attachmentName ?? 'Attachment',
                    _greyBg,
                    _muted,
                    icon: Icons.attach_file_rounded,
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  b.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _style(
                    16.5,
                    _ink,
                    FontWeight.w800,
                  ).copyWith(height: 1.25),
                ),
                const SizedBox(height: 6),
                Text(
                  b.message,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: _style(13.5, _muted).copyWith(height: 1.45),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Flexible(
                      child: _pill(
                        b.courseName,
                        _tint,
                        _primary,
                        icon: Icons.menu_book_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _pill(
                      broadcastTimeLeft(b.validTill),
                      soon ? _orangeBg : _greenBg,
                      soon ? _orange : _green,
                      icon: Icons.schedule_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: _border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Read full notice',
                      style: _style(13, _primary, FontWeight.w700),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: _primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
