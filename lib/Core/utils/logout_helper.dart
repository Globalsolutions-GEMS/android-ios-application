import 'package:erp_app/Core/widgets/app_confirm_dialog.dart';
import 'package:erp_app/Features/Login/screens/login_screen.dart';
import 'package:erp_app/Services/user_service.dart';
import 'package:flutter/material.dart';

/// Common logout popup + flow for all roles.
class LogoutHelper {
  LogoutHelper._();

  static Future<void> confirmAndLogout(BuildContext context) async {
    // Keep navigator before await (drawer may close)
    final navigator = Navigator.of(context, rootNavigator: true);

    final confirmed = await AppConfirmDialog.show(
      context,
      icon: Icons.logout_rounded,
      title: 'Logout?',
      subtitle: 'Are you sure you want to logout?',
      confirmText: 'Yes, Logout',
      cancelText: 'Cancel',
      isDestructive: true,
      compact: true,
    );
    if (!confirmed) return;

    await UserService.logout();

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}