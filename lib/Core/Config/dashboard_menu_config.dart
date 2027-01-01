import 'package:flutter/material.dart';

/// Menu items shown in the app (only implemented screens).
/// menuUniqueId is the web menu id, used by Quick Links.
class MobileMenuItem {
  const MobileMenuItem({
    required this.menuUniqueId,
    required this.title,
    required this.module,
    required this.routeName,
    this.icon,
    this.alwaysAvailable = false,
  });

  final int menuUniqueId;
  final String title;
  final String module;
  final String routeName;
  final IconData? icon;

  /// true = role/module menu check skip, hamesha dikhta hai (web menu ID nahi chahiye).
  final bool alwaysAvailable;
}

/// Implemented menu items. Add a new item here when a new screen is built.
const List<MobileMenuItem> mobileMenuItems = [
  MobileMenuItem(
    menuUniqueId: 47070316,
    title: 'Assignments',
    module: 'E-learning',
    routeName: '/elearning-assignment',
    icon: Icons.assignment_outlined,
  ),
  MobileMenuItem(
    menuUniqueId: 47070316,
    title: 'Teaching Plan',
    module: 'E-learning',
    routeName: '/elearning-teaching-plan',
    icon: Icons.menu_book_outlined,
  ),
  MobileMenuItem(
    menuUniqueId: 47070316,
    title: 'Announcements',
    module: 'E-learning',
    routeName: '/elearning-announcement',
    icon: Icons.campaign_outlined,
  ),
  MobileMenuItem(
    menuUniqueId: 47070316,
    title: 'Discussion Forum',
    module: 'E-learning',
    routeName: '/elearning-discussion-forum',
    icon: Icons.forum_outlined,
  ),

  // Attendance Module
  MobileMenuItem(
    menuUniqueId: 44209147,
    title: 'Mark Attendance',
    module: 'Attendance',
    routeName: '/mark-attendance',
    icon: Icons.fact_check_rounded,
  ),

  // Academic Module
  MobileMenuItem(
    menuUniqueId: 66187385,
    title: 'Create Syllabus',
    module: 'Academic',
    routeName: '/create-syllabus',
    icon: Icons.upload_file_rounded,
  ),
];

// Get menuUniqueId by module + title
int menuIdOf(String module, String title) =>
    mobileMenuItems
        .firstWhere((m) => m.module == module && m.title == title)
        .menuUniqueId;