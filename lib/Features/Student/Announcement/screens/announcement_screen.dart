import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';

import '../Bloc/announcement_bloc.dart';
import '../Bloc/announcement_event.dart';
import '../Bloc/announcement_state.dart';
import '../model/announcement_model.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _amber = Color(0xFFD97706);
const int _pageSize = 10;

class StudentAnnouncementScreen extends StatefulWidget {
  const StudentAnnouncementScreen({
    super.key,
    required this.studentId,
    required this.subjectId,
    required this.courseId,
    required this.subjectName,
    required this.courseName,
    this.academicSessionId,
  });

  final int studentId;
  final int subjectId;
  final int courseId;
  final String subjectName;
  final String courseName;
  final int? academicSessionId;

  @override
  State<StudentAnnouncementScreen> createState() =>
      _StudentAnnouncementScreenState();
}

class _StudentAnnouncementScreenState extends State<StudentAnnouncementScreen> {
  final _search = TextEditingController();
  late final StudentAnnouncementBloc _bloc = StudentAnnouncementBloc(
    studentId: widget.studentId,
    subjectId: widget.subjectId,
    courseId: widget.courseId,
    academicSessionId: widget.academicSessionId,
  );
  int _pageNo = 1;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    _bloc.close();
    super.dispose();
  }

  void _reload() => _bloc.add(const LoadStudentAnnouncements());

  void _markRead(int id) => _bloc.add(MarkStudentAnnouncementRead(id));

  Future<void> _download(StudentAnnouncement a) async {
    _markRead(a.id);
    try {
      final file = await _bloc.downloadAttachment(a.attachmentName!);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) _snack(result.message);
    } catch (_) {
      _snack('Failed to download file');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<StudentAnnouncement> _filtered(List<StudentAnnouncement> items) {
    final q = _search.text.trim().toLowerCase();
    return items.where((a) {
      final date = formatAnnouncementDate(a.validUntil);
      return a.title.toLowerCase().contains(q) ||
          date.contains(q) ||
          date.replaceAll('/', '-').contains(q);
    }).toList();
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
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _ink,
        title: Text('Announcements', style: _style(18, _ink, FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<StudentAnnouncementBloc, StudentAnnouncementState>(
          bloc: _bloc,
          builder: (context, state) {
            if (state is StudentAnnouncementFailed) {
              return _message(
                Icons.error_outline,
                state.message,
                action: FilledButton(
                  onPressed: _reload,
                  style: FilledButton.styleFrom(backgroundColor: _primary),
                  child: const Text('Retry'),
                ),
              );
            }
            if (state is! StudentAnnouncementLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            final filtered = _filtered(state.items);
            final pages = (filtered.length / _pageSize).ceil().clamp(1, 100000);
            final page = _pageNo.clamp(1, pages);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _banner(),
                const SizedBox(height: 14),
                _searchField(),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  _message(Icons.campaign_outlined, 'No announcements found'),
                for (final a
                    in filtered.skip((page - 1) * _pageSize).take(_pageSize))
                  _card(a, !state.readIds.contains(a.id)),
                if (pages > 1) _pager(page, pages),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box(_primary.withValues(alpha: 0.09), 16),
      child: Row(
        children: [
          const Icon(Icons.campaign_outlined, color: _primary, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.subjectName,
                    style: _style(14, _ink, FontWeight.w800)),
                Text(widget.courseName, style: _style(12.5, _muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    OutlineInputBorder outline(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return TextField(
      controller: _search,
      onChanged: (_) => setState(() => _pageNo = 1),
      decoration: InputDecoration(
        hintText: 'Search title or date',
        prefixIcon: const Icon(Icons.search_rounded, color: _muted),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() {
                  _search.clear();
                  _pageNo = 1;
                }),
              ),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: outline(_border),
        enabledBorder: outline(_border),
        focusedBorder: outline(_primary),
      ),
    );
  }

  Widget _card(StudentAnnouncement a, bool isNew) {
    return GestureDetector(
      onTap: () => _markRead(a.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: _box(Colors.white, 16, border: _border),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(a.title, style: _style(15, _ink, FontWeight.w800)),
                ),
                if (isNew)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: _box(_amber.withValues(alpha: 0.12), 20),
                    child:
                        Text('New', style: _style(11.5, _amber, FontWeight.w800)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(a.content, style: _style(13)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.event_busy_outlined, size: 16, color: _muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Valid till ${formatAnnouncementDateTime(a.validUntil)}',
                    style: _style(12.5, _muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (a.hasAttachment)
              InkWell(
                onTap: () => _download(a),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: _box(_page, 10),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined,
                          size: 16, color: _primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(a.attachmentName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _style(12.5)),
                      ),
                      const Icon(Icons.download_rounded,
                          size: 20, color: _primary),
                    ],
                  ),
                ),
              )
            else
              Text('No attachment', style: _style(12.5, _muted)),
          ],
        ),
      ),
    );
  }

  Widget _pager(int page, int pages) {
    return Container(
      decoration: _box(Colors.white, 12, border: _border),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed:
                page > 1 ? () => setState(() => _pageNo = page - 1) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text('Page $page of $pages', style: _style(13, _ink, FontWeight.w700)),
          IconButton(
            onPressed:
                page < pages ? () => setState(() => _pageNo = page + 1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _message(IconData icon, String text, {Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: _muted),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center, style: _style(13, _muted)),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      ),
    );
  }
}
