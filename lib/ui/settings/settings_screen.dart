import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../state/auth_provider.dart';
import '../../state/theme_provider.dart';
import '../widgets/ui_kit.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(authProvider).admin;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Settings',
            subtitle: 'Application preferences and account details',
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 720,
            child: Column(
              children: [
                SurfaceBox(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppTheme.blue,
                        child: Text(
                          (admin?.username ?? 'A')
                              .substring(0, 1)
                              .toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(admin?.fullName ?? '',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                            Text('@${admin?.username ?? ''} · ${admin?.role ?? ''}',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SurfaceBox(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 20),
                        secondary: Icon(
                            isDark ? Icons.dark_mode : Icons.light_mode,
                            color: AppTheme.blue),
                        title: const Text('Dark mode',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text(isDark
                            ? 'Dark theme is active'
                            : 'Light theme is active'),
                        value: isDark,
                        onChanged: (v) => ref
                            .read(themeModeProvider.notifier)
                            .setMode(
                                v ? ThemeMode.dark : ThemeMode.light),
                      ),
                      const Divider(height: 1),
                      const ListTile(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 20),
                        leading:
                            Icon(Icons.calendar_today, color: AppTheme.blue),
                        title: Text('Billable day rule',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text(
                            'Inclusive of arrival and departure day'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(authProvider.notifier)
                          .logout(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
