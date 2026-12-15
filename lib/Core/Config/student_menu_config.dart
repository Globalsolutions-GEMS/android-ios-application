import 'package:flutter/material.dart';

/// Static student menu (same as web StudDashboardMenu).
/// Only implemented screens are listed. Add a new item when a screen is built.
class StudentMenuItem {
  const StudentMenuItem({
    required this.key,
    required this.title,
    required this.module,
    required this.icon,
  });

  final String key; // used to open the screen
  final String title;
  final String module;
  final IconData icon;
}

const List<StudentMenuItem> studentMenuItems = [
  // E-learning module
  StudentMenuItem(
    key: 'assignments',
    title: 'Assignments',
    module: 'E-learning',
    icon: Icons.assignment_outlined,
  ),
  StudentMenuItem(
    key: 'teaching_plan',
    title: 'Teaching Plan',
    module: 'E-learning',
    icon: Icons.menu_book_outlined,
  ),
  StudentMenuItem(
    key: 'announcements',
    title: 'Announcements',
    module: 'E-learning',
    icon: Icons.campaign_outlined,
  ),

  // Attendance module
  StudentMenuItem(
    key: 'attendance_details',
    title: 'Attendance Details',
    module: 'Attendance',
    icon: Icons.fact_check_rounded,
  ),
  StudentMenuItem(
    key: 'scan_qr',
    title: 'Scan QR',
    module: 'Attendance',
    icon: Icons.qr_code_scanner_rounded,
  ),
];