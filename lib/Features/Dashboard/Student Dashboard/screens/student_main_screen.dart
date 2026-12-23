import 'package:erp_app/Core/widgets/app_bottom_nav.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_dashboard_screen.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/screens/student_home_menu_screen.dart';
import 'package:flutter/material.dart';

class StudentMainScreen extends StatefulWidget {
  const StudentMainScreen({super.key});

  @override
  State<StudentMainScreen> createState() => _StudentMainScreenState();
}

class _StudentMainScreenState extends State<StudentMainScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _index == 2 ? 1 : 0,
          children: const [
            StudentHomeMenuScreen(),
            StudentDashboardScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          role: NavRole.student,
          selectedIndex: _index,
          onSelected: (i) {
            if (i == 1) return;
            setState(() => _index = i);
          },
        ),
      );
}