import 'package:erp_app/Core/widgets/app_bottom_nav.dart';
import 'package:erp_app/Features/Dashboard/Faculty%20Dashboard/screens/faculty_dashboard_screen.dart';
import 'package:erp_app/Features/Dashboard/Faculty%20Dashboard/screens/faculty_home_menu_screen.dart';
import 'package:flutter/material.dart';

class FacultyMainScreen extends StatefulWidget {
  const FacultyMainScreen({super.key});

  @override
  State<FacultyMainScreen> createState() => _FacultyMainScreenState();
}

class _FacultyMainScreenState extends State<FacultyMainScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _index == 2 ? 1 : 0,
          children: const [
            FacultyHomeMenuScreen(),
            FacultyDashboardScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          role: NavRole.faculty,
          selectedIndex: _index,
          onSelected: (i) {
            if (i == 1) return;
            setState(() => _index = i);
          },
        ),
      );
}