import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/Core/widgets/app_confirm_dialog.dart';

import '../Bloc/broadcast_list_bloc.dart';
import '../Bloc/broadcast_list_event.dart';
import '../Bloc/broadcast_list_state.dart';
import '../model/broadcast_format.dart';
import '../model/broadcast_model.dart';
import 'broadcast_detail_screen.dart';
import 'broadcast_form_screen.dart';

const Color _primary = Color(0xFF7B61FF);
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
const Color _greyBar = Color(0xFFCBD5E1);

/// Faculty: own broadcasts with filter, create and delete.
class BroadcastListScreen extends StatefulWidget {
  const BroadcastListScreen({super.key});

  @override
  State<BroadcastListScreen> createState() => _BroadcastListScreenState();
}

class _BroadcastListScreenState extends State<BroadcastListScreen> {
  final BroadcastListBloc _bloc = BroadcastListBloc();

  /// 0 = All, 1 = Active, 2 = Expired
  int _filter = 0;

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

  /// The detail page returns true when the faculty confirmed a delete.
  Future<void> _openDetails(BroadcastItem b) async {
    final delete = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BroadcastDetailScreen(item: b)),
    );
    if (delete == true && mounted) _bloc.add(DeleteBroadcast(b.id));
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
            if (state is BroadcastListLoaded) return _loaded(state.items);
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

  Widget _emptyState({
    required String title,
    required String subtitle,
    bool showCreate = false,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: _tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.campaign_outlined,
                size: 36,
                color: _primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: _style(16, _ink, FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: _style(13, _muted),
            ),
            if (showCreate) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _openForm,
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create broadcast'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _loaded(List<BroadcastItem> all) {
    if (all.isEmpty) {
      return _emptyState(
        title: 'No broadcasts yet',
        subtitle: 'Send a notice to all students of your course.',
        showCreate: true,
      );
    }

    final activeCount = all.where((b) => !b.expired).length;
    final expiredCount = all.length - activeCount;
    final shown = switch (_filter) {
      1 => all.where((b) => !b.expired).toList(),
      2 => all.where((b) => b.expired).toList(),
      _ => all,
    };

    return Column(
      children: [
        _filters(all.length, activeCount, expiredCount),
        Expanded(
          child:
              shown.isEmpty
                  ? _emptyState(
                    title:
                        _filter == 1
                            ? 'No active broadcasts'
                            : 'No expired broadcasts',
                    subtitle: 'Nothing to show in this filter.',
                  )
                  : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _card(shown[i]),
                  ),
        ),
      ],
    );
  }

  Widget _filters(int all, int active, int expired) {
    Widget chip(int value, String label, int count) {
      final selected = _filter == value;
      return GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: _box(
            selected ? _primary : Colors.white,
            20,
            border: selected ? _primary : _border,
          ),
          child: Text(
            '$label  $count',
            style: _style(
              12.5,
              selected ? Colors.white : _ink,
              FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          chip(0, 'All', all),
          const SizedBox(width: 8),
          chip(1, 'Active', active),
          const SizedBox(width: 8),
          chip(2, 'Expired', expired),
        ],
      ),
    );
  }

  // ---------- card ----------

  Widget _pill(String text, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: _box(bg, 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: fg),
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

  Widget _card(BroadcastItem b) {
    final expired = b.expired;
    final soon = !expired && broadcastEndsSoon(b.validTill);

    final statusText = expired ? 'Expired' : broadcastTimeLeft(b.validTill);
    final statusBg = expired ? _greyBg : (soon ? _orangeBg : _greenBg);
    final statusFg = expired ? _muted : (soon ? _orange : _green);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: _box(Colors.white, 16, border: _border),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openDetails(b),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: expired ? _greyBar : _green,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(16),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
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
                                style: _style(15.5, _ink, FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _pill(
                              statusText,
                              statusBg,
                              statusFg,
                              icon:
                                  expired
                                      ? Icons.hourglass_disabled_rounded
                                      : Icons.schedule_rounded,
                            ),
                            const SizedBox(width: 6),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            b.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _style(13, _muted).copyWith(height: 1.4),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _pill(
                              b.courseName,
                              _tint,
                              _primary,
                              icon: Icons.menu_book_outlined,
                            ),
                            _pill(
                              b.programmeName,
                              _greyBg,
                              _muted,
                              icon: Icons.school_outlined,
                            ),
                            if (b.hasAttachment)
                              _pill(
                                b.attachmentName ?? 'Attachment',
                                _greyBg,
                                _muted,
                                icon: Icons.attach_file_rounded,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                expired
                                    ? 'Expired ${broadcastTimeAgo(b.validTill)}'
                                    : 'Valid till ${broadcastFormatDateTime(b.validTill)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _style(12, _muted),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: _red,
                                size: 21,
                              ),
                              onPressed: () => _confirmDelete(b),
                            ),
                          ],
                        ),
                      ],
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
