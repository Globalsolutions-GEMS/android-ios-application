import 'package:erp_app/Core/widgets/app_bottom_nav.dart';
import 'package:erp_app/Core/widgets/profile_menu_button.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_bloc.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/qr_scan_screen.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/standard_fees_card.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_profile_card.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_summary_cards.dart';
import 'package:erp_app/Features/Student/Attendance/Bloc/attendance_summary_bloc.dart';
import 'package:erp_app/Features/Student/Attendance/Bloc/attendance_summary_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/other_fees_card.dart';

// Dashboard for students
class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  static const Color _grey = Color(0xFF64748B);
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];

  int _selectedIndex = 0;
  String _instituteName = '';
  String _instituteAddress = '';
  String _userName = '';
  String _lastLoginTime = '';

  final StudentDashboardBloc _dashboardBloc = StudentDashboardBloc()
    ..add(const LoadStudentDashboard());
  final AttendanceSummaryBloc _attendanceBloc = AttendanceSummaryBloc()
    ..add(const LoadAttendanceSummary());

  @override
  void initState() {
    super.initState();
    _loadHeader();
  }

  @override
  void dispose() {
    _dashboardBloc.close();
    _attendanceBloc.close();
    super.dispose();
  }

  // Read values saved at login
  Future<void> _loadHeader() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _instituteName = preferences.getString('institute_name') ?? '';
      _instituteAddress = preferences.getString('institute_address') ?? '';
      _userName = preferences.getString('user_name') ?? '';
      _lastLoginTime = preferences.getString('last_login_time') ?? '';
    });
  }

  String _formatDate(DateTime date) =>
      '${_days[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} ${date.year}';

  String _formatLastLogin() {
    final parsed = DateTime.tryParse(_lastLoginTime);
    if (parsed == null) return 'First Login';
    final time = parsed.toLocal();
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '${time.day} ${_months[time.month - 1]} ${time.year}, $hour:$minute $period';
  }

  // Open camera to scan the teacher's QR
  void _openQrScan() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
  }

  Widget _infoRow(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 15, color: _grey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, color: _grey)),
          ),
        ],
      );

  PreferredSizeWidget _buildAppBar() => AppBar(
        toolbarHeight: 76,
        titleSpacing: 16,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _instituteName.isNotEmpty ? _instituteName : 'Institute',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            if (_instituteAddress.trim().isNotEmpty)
              Text(
                _instituteAddress,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: _grey),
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
      );

    Widget _buildWelcome() =>
      BlocBuilder<StudentDashboardBloc, StudentDashboardState>(
        bloc: _dashboardBloc,
        builder: (context, state) {
          final profile =
              state is StudentDashboardLoaded ? state.profile : null;
          final name = (profile?.name.isNotEmpty ?? false)
              ? profile!.name
              : _userName;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back, $name!',
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _infoRow(Icons.calendar_today_outlined, _formatDate(DateTime.now())),
              const SizedBox(height: 4),
              _infoRow(Icons.access_time_rounded,
                  'Last login: ${_formatLastLogin()}'),
            ],
          );
        },
      );

  Widget _buildProfile() =>
      BlocBuilder<StudentDashboardBloc, StudentDashboardState>(
        bloc: _dashboardBloc,
        builder: (context, state) {
          if (state is StudentDashboardLoaded) {
            final profile = state.profile;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: profile == null
                  ? const Text('Unable to load profile',
                      style: TextStyle(color: Colors.red))
                  : StudentProfileCard(profile: profile),
            );
          }
          if (state is StudentDashboardFailed) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(state.message,
                  style: const TextStyle(color: Colors.red)),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: _buildAppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            _buildWelcome(),
            const SizedBox(height: 16),
            _buildProfile(),
            StudentSummaryCards(
              attendanceBloc: _attendanceBloc,
              dashboardBloc: _dashboardBloc,
            ),
            const SizedBox(height: 16),
            StandardFeesCard(bloc: _dashboardBloc),
            const SizedBox(height: 16),
            OtherFeesCard(bloc: _dashboardBloc),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.qr_code_scanner_rounded, size: 32),
                title: const Text('Scan QR'),
                subtitle: const Text('Mark your attendance'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openQrScan,
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openQrScan,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('Scan QR'),
        ),
        bottomNavigationBar: AppBottomNav(
          role: NavRole.student,
          selectedIndex: _selectedIndex,
          onSelected: (i) => setState(() => _selectedIndex = i),
        ),
      );
}