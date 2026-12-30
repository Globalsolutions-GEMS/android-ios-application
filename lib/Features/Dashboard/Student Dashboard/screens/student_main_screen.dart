import 'package:erp_app/Core/widgets/app_bottom_nav.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_dashboard_screen.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_home_menu_screen.dart';
import 'package:erp_app/Features/Student/Broadcast/screens/broadcast_screen.dart';
import 'package:flutter/material.dart';

class StudentMainScreen extends StatefulWidget {
  const StudentMainScreen({super.key});

  @override
  State<StudentMainScreen> createState() => _StudentMainScreenState();
}

class _StudentMainScreenState extends State<StudentMainScreen> {
  int _index = 0;

  // 0 = Broadcast tab never opened. Every visit gets a new key,
  // so the list reloads fresh data (and expired ones disappear).
  int _broadcastVisit = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            const StudentHomeMenuScreen(),
            _broadcastVisit == 0
                ? const SizedBox.shrink()
                : StudentBroadcastScreen(key: ValueKey(_broadcastVisit)),
            const StudentDashboardScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          role: NavRole.student,
          selectedIndex: _index,
          onSelected: (i) {
            if (i == _index) return;
            setState(() {
              if (i == 1) _broadcastVisit++;
              _index = i;
            });
          },
        ),
      );
}