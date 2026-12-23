import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/widgets/app_confirm_dialog.dart';

import '../Bloc/broadcast_list_bloc.dart';
import '../Bloc/broadcast_list_event.dart';
import '../Bloc/broadcast_list_state.dart';
import '../model/broadcast_model.dart';
import 'broadcast_form_screen.dart';

const Color _primary = Color(0xFF7B61FF);
const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _red = Color(0xFFDC2626);
const Color _green = Color(0xFF16A34A);

/// Faculty: list of own broadcasts with create / delete.
class BroadcastListScreen extends StatefulWidget {
  const BroadcastListScreen({super.key});

  @override
  State<BroadcastListScreen> createState() => _BroadcastListScreenState();
}

class _BroadcastListScreenState extends State<BroadcastListScreen> {
  final BroadcastListBloc _bloc = BroadcastListBloc();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _reload() => _bloc.add(const LoadBroadcasts());

  void _snack(String message, {Color color = _green}) {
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

  Future<void> _openForm() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const BroadcastFormScreen()),
    );
    if (created == true) {
      _snack('Broadcast created successfully!');
      _reload();
    }
  }

  Future<void> _confirmDelete(BroadcastItem b) async {
    final ok = await AppConfirmDialog.show(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete broadcast?',
      message: 'This broadcast will be removed for all students.',
      confirmText: 'Delete',
      isDestructive: true,
      compact: true,
    );
    if (ok && mounted) _bloc.add(DeleteBroadcast(b.id));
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
        title: Text('Broadcasts', style: _style(18, _ink, FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create'),
      ),
      body: SafeArea(
        child: BlocConsumer<BroadcastListBloc, BroadcastListState>(
          bloc: _bloc,
          listener: (context, state) {
            if (state is BroadcastListLoaded) {
              if (state.error != null) _snack(state.error!, color: _red);
              // info is only used for "Broadcast deleted"
              if (state.info != null) _snack(state.info!, color: _red);
            }
          },
          builder: (context, state) {
            if (state is BroadcastListFailed) return _failed(state.message);
            if (state is BroadcastListLoaded) {
              return state.items.isEmpty ? _empty() : _list(state.items);
            }
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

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

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.campaign_outlined, size: 44, color: _muted),
            const SizedBox(height: 12),
            Text('No broadcasts yet', style: _style(16, _ink, FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              'Tap Create to send a broadcast to your students.',
              textAlign: TextAlign.center,
              style: _style(13, _muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(List<BroadcastItem> items) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _card(items[i]),
    );
  }

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: _box(bg, 20),
      child: Text(text, style: _style(11.5, fg, FontWeight.w600)),
    );
  }

  Widget _statusChip(bool expired) =>
      expired
          ? _chip('Expired', const Color(0xFFF1F5F9), _muted)
          : _chip('Active', const Color(0xFFDCFCE7), _green);

  Widget _card(BroadcastItem b) {
    final expired = b.expired;
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _box(Colors.white, 14, border: _border),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showDetails(b),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _style(15, _ink, FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(expired),
                    IconButton(
                      tooltip: 'Delete',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: _red,
                        size: 22,
                      ),
                      onPressed: () => _confirmDelete(b),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    b.message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: _style(13, _muted),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _chip(b.courseName, const Color(0xFFF5F3FF), _primary),
                    _chip(b.programmeName, const Color(0xFFF1F5F9), _muted),
                    if ((b.academicSessionName ?? '').isNotEmpty)
                      _chip(
                        b.academicSessionName!,
                        const Color(0xFFF1F5F9),
                        _muted,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 15, color: _muted),
                    const SizedBox(width: 6),
                    Text(
                      'Valid till ${formatBroadcastDateTime(b.validTill)}',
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

  void _showDetails(BroadcastItem b) {
    Widget row(String label, String? value) {
      if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(label, style: _style(12.5, _muted)),
            ),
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
      builder:
          (_) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          b.title,
                          style: _style(17, _ink, FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _statusChip(b.expired),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(b.message, style: _style(14, _ink)),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: _border),
                  row('Programme', b.programmeName),
                  row('Course', b.courseName),
                  row('Session', b.academicSessionName),
                  row(
                    'Created',
                    b.createdAt == null
                        ? null
                        : formatBroadcastDateTime(b.createdAt!),
                  ),
                  row('Valid till', formatBroadcastDateTime(b.validTill)),
                  row(
                    'Expired at',
                    b.expiredAt == null
                        ? null
                        : formatBroadcastDateTime(b.expiredAt!),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
