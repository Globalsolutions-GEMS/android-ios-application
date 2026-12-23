import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Bloc/broadcast_bloc.dart';
import '../Bloc/broadcast_event.dart';
import '../Bloc/broadcast_state.dart';
import '../model/broadcast_model.dart';

const Color _primary = Color(0xFF7656E8);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);

/// dd/MM/yyyy, 3:30 PM
String _formatDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '${two(d.day)}/${two(d.month)}/${d.year}, $hour:${two(d.minute)} $period';
}

/// Student: broadcasts for own programme and course.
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
    // Re-check expiry while the screen stays open.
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
            Icon(icon, size: 44, color: _muted),
            const SizedBox(height: 12),
            Text(title, style: _style(16, _ink, FontWeight.w600)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: _style(13, _muted)),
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
    final visible = q.isEmpty
        ? active
        : active
            .where((b) =>
                b.title.toLowerCase().contains(q) ||
                b.message.toLowerCase().contains(q))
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
              suffixIcon: _query.isEmpty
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _primary),
              ),
            ),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? _message(
                  Icons.search_off_rounded,
                  'No matching broadcasts',
                  'Try a different word.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _card(visible[i]),
                ),
        ),
      ],
    );
  }

  // ---------- card ----------

  Widget _chip(IconData? icon, String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
              style: _style(11.5, fg, FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(StudentBroadcastItem b) {
    final faculty = (b.facultyName ?? '').trim();
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _box(Colors.white, 14, border: _border),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showDetails(b),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _style(15, _ink, FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  b.message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _style(13, _muted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _chip(null, b.courseName, const Color(0xFFF5F3FF), _primary),
                    if (faculty.isNotEmpty)
                      _chip(Icons.person_outline_rounded, faculty,
                          const Color(0xFFF1F5F9), _muted),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 15, color: _muted),
                    const SizedBox(width: 6),
                    Text(
                      'Valid till ${_formatDateTime(b.validTill)}',
                      style: _style(12, _muted),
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

  // ---------- details ----------

  void _showDetails(StudentBroadcastItem b) {
    Widget row(String label, String? value) {
      if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 90, child: Text(label, style: _style(12.5, _muted))),
            Expanded(child: Text(value, style: _style(12.5, _ink))),
          ],
        ),
      );
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(b.title, style: _style(17, _ink, FontWeight.w700)),
              const SizedBox(height: 12),
              SelectableText(b.message, style: _style(14, _ink)),
              const SizedBox(height: 12),
              const Divider(height: 1, color: _border),
              row('From', b.facultyName),
              row('Course', b.courseName),
              row('Programme', b.programmeName),
              row('Session', b.academicSessionName),
              row('Posted',
                  b.createdAt == null ? null : _formatDateTime(b.createdAt!)),
              row('Valid till', _formatDateTime(b.validTill)),
            ],
          ),
        ),
      ),
    );
  }
}