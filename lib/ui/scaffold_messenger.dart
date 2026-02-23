import 'package:flutter/material.dart';

final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class AppMessenger {
  static void success(String message) {
    _show(
      backgroundColor: Colors.green.shade600,
      icon: Icons.check_circle,
      message: message,
    );
  }

  static void error(String message) {
    _show(
      backgroundColor: Colors.red.shade600,
      icon: Icons.error,
      message: message,
    );
  }

  static void info(String message) {
    _show(
      backgroundColor: Colors.blueGrey.shade700,
      icon: Icons.info,
      message: message,
    );
  }

  static void _show({
    required String message,
    required Color backgroundColor,
    required IconData icon,
  }) {
    final messenger = appMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..clearMaterialBanners()
      ..showMaterialBanner(
        MaterialBanner(
          backgroundColor: backgroundColor,

          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: const EdgeInsets.all(16),
          leading: Icon(icon, color: Colors.white),
          content: Text(message, style: const TextStyle(color: Colors.white)),
          actions: [
            TextButton(
              onPressed: () => messenger.hideCurrentMaterialBanner(),
              child: const Text(
                'DISMISS',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );

    // ⏳ Auto dismiss
    Future.delayed(const Duration(seconds: 3), () {
      messenger.hideCurrentMaterialBanner();
    });
  }
}
