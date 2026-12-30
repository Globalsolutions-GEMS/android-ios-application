import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../Bloc/broadcast_attachment_bloc.dart';
import '../Bloc/broadcast_attachment_event.dart';
import '../Bloc/broadcast_attachment_state.dart';
import '../model/broadcast_format.dart';
import '../model/broadcast_model.dart';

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

/// Student: full page view of one broadcast.
class StudentBroadcastDetailScreen extends StatefulWidget {
  const StudentBroadcastDetailScreen({super.key, required this.item});

  final StudentBroadcastItem item;

  @override
  State<StudentBroadcastDetailScreen> createState() =>
      _StudentBroadcastDetailScreenState();
}

class _StudentBroadcastDetailScreenState
    extends State<StudentBroadcastDetailScreen> {
  final StudentBroadcastAttachmentBloc _bloc = StudentBroadcastAttachmentBloc();

  StudentBroadcastItem get item => widget.item;

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _snack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: Colors.white)),
          backgroundColor: color,
        ),
      );
  }

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(text: '${item.title}\n\n${item.message}'),
    );
    _snack('Copied to clipboard', _green);
  }

  BoxDecoration _card({Color color = Colors.white, Color border = _border}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      );

  IconData _fileIcon(String? name) {
    final ext = (name ?? '').split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_outlined;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_outlined;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_outlined;
      default:
        return Icons.description_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final faculty = (item.facultyName ?? '').trim();
    final expired = item.expired;
    final soon = broadcastEndsSoon(item.validTill);

    final statusText = expired ? 'Expired' : broadcastTimeLeft(item.validTill);
    final statusBg = expired ? _greyBg : (soon ? _orangeBg : _greenBg);
    final statusFg = expired ? _muted : (soon ? _orange : _green);

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _ink,
        title: const Text(
          'Broadcast',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy_rounded),
            onPressed: _copy,
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<StudentBroadcastAttachmentBloc,
            StudentBroadcastAttachmentState>(
          bloc: _bloc,
          listener: (context, state) {
            if (state is StudentBroadcastAttachmentFailed) {
              _snack(state.message, _red);
            }
          },
          builder: (context, attachmentState) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // ---- header ----
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _card(
                    color: _tint,
                    border: const Color(0xFFE2DAFF),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              broadcastInitials(faculty),
                              style: const TextStyle(
                                fontSize: 16,
                                color: _primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  faculty.isEmpty ? 'Faculty' : faculty,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: _ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.createdAt == null
                                      ? 'Broadcast'
                                      : 'Posted ${broadcastTimeAgo(item.createdAt!)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 22,
                          color: _ink,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule_rounded, size: 14, color: statusFg),
                            const SizedBox(width: 6),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: statusFg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ---- message ----
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: _card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('MESSAGE'),
                      const SizedBox(height: 10),
                      SelectableText(
                        item.message,
                        style: const TextStyle(
                          fontSize: 15.5,
                          color: _ink,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

                // ---- attachment ----
                if (item.hasAttachment) ...[
                  const SizedBox(height: 14),
                  _attachmentCard(
                    attachmentState is StudentBroadcastAttachmentBusy,
                  ),
                ],
                const SizedBox(height: 14),

                // ---- details ----
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('DETAILS'),
                      const SizedBox(height: 6),
                      _info(Icons.menu_book_outlined, 'Course', item.courseName),
                      _info(
                        Icons.school_outlined,
                        'Programme',
                        item.programmeName,
                      ),
                      _info(
                        Icons.calendar_month_outlined,
                        'Session',
                        item.academicSessionName,
                      ),
                      _info(
                        Icons.send_outlined,
                        'Posted',
                        item.createdAt == null
                            ? null
                            : broadcastFormatDateTime(item.createdAt!),
                      ),
                      _info(
                        Icons.event_available_outlined,
                        'Valid till',
                        broadcastFormatDateTime(item.validTill),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        color: _muted,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _attachmentCard(bool busy) {
    final name = item.attachmentName ?? 'Attachment';
    final size = broadcastFileSize(item.attachmentSize);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('ATTACHMENT'),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_fileIcon(name), color: _primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (size.isNotEmpty)
                      Text(
                        size,
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      busy
                          ? null
                          : () => _bloc.add(
                            OpenStudentBroadcastAttachment(
                              broadcastId: item.id,
                              fileName: name,
                            ),
                          ),
                  icon:
                      busy
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(busy ? 'Please wait...' : 'Open'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed:
                    busy
                        ? null
                        : () => _bloc.add(
                          ShareStudentBroadcastAttachment(
                            broadcastId: item.id,
                            fileName: name,
                          ),
                        ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  side: const BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Icon(Icons.share_outlined, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String label, String? value) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: _primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11.5, color: _muted),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: _ink,
                    fontWeight: FontWeight.w600,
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