import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:erp_app/Features/Student/Workspace/screens/student_workspace_screen.dart';
import 'package:erp_app/Core/Config/student_menu_config.dart';
import 'package:erp_app/Core/theme/app_theme.dart';
import 'package:erp_app/Core/widgets/profile_menu_button.dart';
import 'package:erp_app/Features/Profile/Bloc/profile_bloc.dart';
import 'package:erp_app/Features/Profile/Bloc/profile_event.dart';
import 'package:erp_app/Features/Profile/Bloc/profile_state.dart';
import 'package:erp_app/Features/Student/Attendance/screens/attendance_overview_screen.dart';
import 'package:erp_app/Core/widgets/institute_logo.dart';

import 'qr_scan_screen.dart';

const Color _grey = Color(0xFF64748B);
const Color _dark = Color(0xFF0F172A);
const Color _background = Color(0xFFF6F7FB);

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

class StudentHomeMenuScreen extends StatelessWidget {
  const StudentHomeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileBloc()..add(const ProfileLoadRequested()),
      child: const _StudentHomeView(),
    );
  }
}

class _StudentHomeView extends StatefulWidget {
  const _StudentHomeView();

  @override
  State<_StudentHomeView> createState() => _StudentHomeViewState();
}

class _StudentHomeViewState extends State<_StudentHomeView> {
  String _instituteName = '';
  String _instituteAddress = '';
  String _lastLoginTime = '';
  final Set<String> _expandedModules = {};

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _instituteName = preferences.getString('institute_name') ?? '';
      _instituteAddress = preferences.getString('institute_address') ?? '';
      _lastLoginTime = preferences.getString('last_login_time') ?? '';
    });
  }

  String _formatLastLogin(String value) {
    final t = DateTime.tryParse(value)?.toLocal();
    if (t == null) return 'First Login';
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour >= 12 ? 'PM' : 'AM';
    return '${t.day} ${_months[t.month - 1]} ${t.year} at $hour:$minute $period';
  }

  Map<String, dynamic> _student(ProfileState state) {
    if (state is ProfileDataState) {
      final s = state.profile.raw['student'];
      if (s is Map) return Map<String, dynamic>.from(s);
    }
    return const {};
  }

  String _studentName(Map<String, dynamic> s) {
    final full = s['unicodeName']?.toString().trim() ?? '';
    if (full.isNotEmpty) return full;
    return [s['firstName'], s['surname']]
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .map((e) => e.toString().trim())
        .join(' ');
  }

  String _courseInfo(Map<String, dynamic> s) {
    final course = s['course'] is Map ? s['course'] as Map : const {};
    final section =
        s['section'] is Map ? (s['section'] as Map)['sectionName'] : null;
    final session =
        s['academicSession'] is Map
            ? (s['academicSession'] as Map)['sessionName']
            : null;
    return [
      course['shortName'] ?? course['courseName'],
      if (section != null) 'Section $section',
      session,
    ].where((e) => e != null && e.toString().isNotEmpty).join('  •  ');
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  // Open screen by menu key (see student_menu_config.dart)
  void _openMenu(String key) {
    switch (key) {
      case 'assignments':
        _open(
          const StudentWorkspaceScreen(activity: StudentActivity.assignments),
        );
        break;
      case 'teaching_plan':
        _open(
          const StudentWorkspaceScreen(activity: StudentActivity.teachingPlan),
        );
        break;
      case 'announcements':
        _open(const StudentWorkspaceScreen(
          activity: StudentActivity.announcements,
        ));
        break;
      case 'attendance_details':
        _open(const AttendanceOverviewScreen());
        break;
      case 'scan_qr':
        _open(const QrScanScreen());
        break;
    }
  }

  ({IconData icon, Color color}) _moduleInfo(String module) {
    switch (module) {
      case 'E-learning':
        return (icon: Icons.school, color: const Color(0xFF7656E8));
      case 'Attendance':
        return (icon: Icons.how_to_reg, color: const Color(0xFF0EA5E9));
      default:
        return (icon: Icons.apps, color: _grey);
    }
  }

  _MenuItem _toCard(StudentMenuItem item) {
    switch (item.module) {
      case 'E-learning':
        return _MenuItem(
          title: item.title,
          subtitle: switch (item.key) {
            'assignments' => 'View and submit assignments',
            'teaching_plan' => 'Planned topics by date',
            'announcements' => 'Notices from your faculty',
            _ => 'Open',
          },
          icon: item.icon,
          color: const Color(0xFF7656E8),
          tint: const Color(0xFFF5F3FF),
          onTap: () => _openMenu(item.key),
        );
      case 'Attendance':
        return _MenuItem(
          title: item.title,
          subtitle:
              item.key == 'scan_qr'
                  ? 'Mark your attendance'
                  : 'Subject wise and records',
          icon: item.icon,
          color: const Color(0xFF0EA5E9),
          tint: const Color(0xFFE0F2FE),
          onTap: () => _openMenu(item.key),
        );
      default:
        return _MenuItem(
          title: item.title,
          subtitle: 'Manage',
          icon: item.icon,
          color: _grey,
          tint: const Color(0xFFF1F5F9),
          onTap: () => _openMenu(item.key),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsByModule = <String, List<StudentMenuItem>>{};
    for (final item in studentMenuItems) {
      itemsByModule.putIfAbsent(item.module, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: _background,
        appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: 16,
        title: Row(
          children: [
            const InstituteLogo(size: 48),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _instituteName.isNotEmpty ? _instituteName : 'Institute',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_instituteAddress.trim().isNotEmpty)
                    Text(
                      _instituteAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: _grey),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const ProfileMenuButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) => _welcomeCard(state),
            ),
            const SizedBox(height: 14),
            _sectionHeader('Modules'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 11) / 2;
                return Column(
                  children: [
                    for (final entry in itemsByModule.entries)
                      _moduleSection(entry.key, entry.value, cardWidth),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          decoration: BoxDecoration(
            color: AppTheme.primaryViolet,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _moduleSection(
    String module,
    List<StudentMenuItem> items,
    double cardWidth,
  ) {
    final isExpanded = _expandedModules.contains(module);
    final info = _moduleInfo(module);
    final cards = items.map(_toCard).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() {
            if (isExpanded) {
              _expandedModules.remove(module);
            } else {
              _expandedModules
                ..clear()
                ..add(module);
            }
          }),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isExpanded
                    ? info.color.withValues(alpha: 0.5)
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: info.color),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: info.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(info.icon, color: info.color, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  module,
                                  style: const TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${items.length} options',
                                  style: const TextStyle(
                                    color: _grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: info.color.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: info.color,
                              size: 18,
                            ),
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
        const SizedBox(height: 6),
        if (isExpanded)
          Wrap(
            spacing: 11,
            runSpacing: 11,
            children: [
              for (final c in cards)
                SizedBox(width: cardWidth, child: _MenuCard(item: c)),
            ],
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _welcomeCard(ProfileState state) {
    final student = _student(state);
    final name = _studentName(student);
    final info = _courseInfo(student);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.primaryViolet.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Welcome back,',
                style: TextStyle(fontSize: 11, color: _dark),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  name.isNotEmpty ? '$name!' : 'Student!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _dark,
                  ),
                ),
              ),
            ],
          ),
          if (info.isNotEmpty) ...[
            const SizedBox(height: 4),
            _infoRow(Icons.school_outlined, info),
          ],
          const SizedBox(height: 2),
          _infoRow(
            Icons.access_time,
            'Last login: ${_formatLastLogin(_lastLoginTime)}',
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 13, color: _grey),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: _grey),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tint,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color tint;
  final VoidCallback onTap;
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF0F1F5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: item.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(item.icon, color: item.color, size: 18),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: item.color, size: 16),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _dark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _grey, fontSize: 10, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
