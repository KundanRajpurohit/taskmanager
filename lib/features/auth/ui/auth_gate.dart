import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskmanager/features/auth/state/auth_provider.dart';
import 'package:taskmanager/features/auth/ui/login_screen.dart';
import 'package:taskmanager/features/auth/ui/register_screen.dart';
import 'package:taskmanager/features/auth/ui/splash_screen.dart';
import 'package:taskmanager/features/tasks/ui/task_list_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    switch (auth.status) {
      case AuthStatus.checking:
        return const SplashScreen();

      case AuthStatus.authenticated:
        return const TaskListScreen();

      case AuthStatus.unauthenticated:
        return auth.flow == AuthFlow.login
            ? const LoginScreen()
            : const RegisterScreen();
    }
  }
}
