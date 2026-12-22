import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'state/auth_provider.dart';
import 'state/theme_provider.dart';
import 'ui/login/login_screen.dart';
import 'ui/shell/app_shell.dart';

class SchoolAccommodationApp extends ConsumerWidget {
  const SchoolAccommodationApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'School Accommodation Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: auth.isAuthenticated ? const AppShell() : const LoginScreen(),
    );
  }
}
