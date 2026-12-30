import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../state/auth_provider.dart';
import '../../state/house_provider.dart';
import '../../state/theme_provider.dart';
import '../allocation/allocation_screen.dart';
import '../daily/daily_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../houses/houses_screen.dart';
import '../payments/payments_screen.dart';
import '../periods/periods_screen.dart';
import '../reports/reports_screen.dart';
import '../residential/residential_screen.dart';
import '../rooms/rooms_screen.dart';
import '../settings/settings_screen.dart';
import '../students/students_screen.dart';
import '../../state/navigation_provider.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  // _index driven by shellIndexProvider

  static const _sections = <_Section>[
    _Section('Dashboard', Icons.space_dashboard_outlined),
    _Section('Houses', Icons.home_work_outlined),
    _Section('Rooms', Icons.meeting_room_outlined),
    _Section('Students', Icons.groups_outlined),
    _Section('Room Allocation', Icons.assignment_ind_outlined),
    _Section('Three-Month Payments', Icons.event_repeat_outlined),
    _Section('Residential Management', Icons.hotel_outlined),
    _Section('Daily Accommodation', Icons.today_outlined),
    _Section('Payment Management', Icons.payments_outlined),
    _Section('Reports', Icons.insert_chart_outlined),
    _Section('Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(authProvider).admin;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    ref.listen<int?>(openRoomsForHouseProvider, (_, next) {
      if (next != null) ref.read(shellIndexProvider.notifier).state = 2;
    });

    return Scaffold(
      body: Row(
        children: [
          // ---- Sidebar ----
          Container(
            width: 260,
            color: AppTheme.navy,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                            cacheWidth: 96,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Accommodation',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'ICU Administration',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white12, height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    itemCount: _sections.length,
                    itemBuilder: (_, i) {
                      final s = _sections[i];
                      final idx = ref.watch(shellIndexProvider);
                      final selected = i == idx;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Material(
                          color: selected
                              ? AppTheme.blue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            hoverColor: Colors.white10,
                            onTap: () => ref.read(shellIndexProvider.notifier).state = i,
                            child: Container(
                              height: 44,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Icon(
                                    s.icon,
                                    size: 20,
                                    color: selected
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      s.label,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Colors.white70,
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white12, height: 1),
                // Admin info
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppTheme.blue,
                        child: Text(
                          (admin?.username ?? 'A')
                              .substring(0, 1)
                              .toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              admin?.username ?? '',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              admin?.role ?? '',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Theme toggle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    hoverColor: Colors.white10,
                    onTap: () =>
                        ref.read(themeModeProvider.notifier).toggle(),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Icon(
                            isDark ? Icons.light_mode : Icons.dark_mode,
                            color: Colors.white70,
                            size: 18,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            isDark ? 'Light mode' : 'Dark mode',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Logout
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    hoverColor: Colors.white10,
                    onTap: () => ref.read(authProvider.notifier).logout(),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: const Row(
                        children: [
                          Icon(Icons.logout, color: Colors.white70, size: 18),
                          SizedBox(width: 12),
                          Text(
                            'Logout',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ---- Content ----
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: isDarkTheme
                        ? const Color(0xFF111C2E)
                        : Colors.white,
                    border: Border(
                      bottom: BorderSide(
                        color: isDarkTheme
                            ? const Color(0xFF22324A)
                            : AppTheme.border,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _sections[ref.watch(shellIndexProvider)].label,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDarkTheme
                              ? const Color(0xFF16243A)
                              : AppTheme.blueSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person_outline,
                                size: 16,
                                color: isDarkTheme
                                    ? const Color(0xFF60A5FA)
                                    : AppTheme.blue),
                            const SizedBox(width: 6),
                            Text(
                              admin?.fullName ?? '',
                              style: TextStyle(
                                color: isDarkTheme
                                    ? const Color(0xFF60A5FA)
                                    : AppTheme.blue,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _body(ref.watch(shellIndexProvider))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(int i) {
    switch (i) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const HousesScreen();
      case 2:
        return const RoomsScreen();
      case 3:
        return const StudentsScreen();
      case 4:
        return const AllocationScreen();
      case 5:
        return const PeriodsScreen();
      case 6:
        return const ResidentialScreen();
      case 7:
        return const DailyScreen();
      case 8:
        return const PaymentsScreen();
      case 9:
        return const ReportsScreen();
      case 10:
        return const SettingsScreen();
      default:
        return const DashboardScreen();
    }
  }
}

class _Section {
  final String label;
  final IconData icon;
  const _Section(this.label, this.icon);
}
