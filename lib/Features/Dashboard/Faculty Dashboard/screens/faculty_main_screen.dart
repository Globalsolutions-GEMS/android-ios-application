import 'package:erp_app/Core/widgets/app_bottom_nav.dart';
import 'package:erp_app/Features/Dashboard/Faculty%20Dashboard/screens/faculty_dashboard_screen.dart';
import 'package:erp_app/Features/Dashboard/Faculty%20Dashboard/screens/faculty_home_menu_screen.dart';
import 'package:erp_app/Features/Faculty/Broadcast/screens/broadcast_list_screen.dart';
import 'package:flutter/material.dart';

class FacultyMainScreen extends StatefulWidget {
  const FacultyMainScreen({super.key});

  @override
  State<FacultyMainScreen> createState() => _FacultyMainScreenState();
}

class _FacultyMainScreenState extends State<FacultyMainScreen> {
  int _index = 0;

  // 0 = Broadcast tab never opened. Every visit gets a new key,
  // so the list reloads fresh data (and expired ones disappear).
  int _broadcastVisit = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _index,
      children: [
        const FacultyHomeMenuScreen(),
        _broadcastVisit == 0
            ? const SizedBox.shrink()
            : BroadcastListScreen(key: ValueKey(_broadcastVisit)),
        const FacultyDashboardScreen(),
      ],
    ),
    bottomNavigationBar: AppBottomNav(
      role: NavRole.faculty,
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
