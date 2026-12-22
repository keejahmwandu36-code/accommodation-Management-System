import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  static const _sections = <_Section>[
    _Section('Dashboard', Icons.dashboard_outlined),
    _Section('Houses', Icons.home_work_outlined),
    _Section('Rooms', Icons.meeting_room_outlined),
    _Section('Students', Icons.people_outline),
    _Section('Room Allocation', Icons.assignment_ind_outlined),
    _Section('Three-Month Payments', Icons.event_repeat_outlined),
    _Section('Residential Management', Icons.hotel_outlined),
    _Section('Daily Accommodation', Icons.today_outlined),
    _Section('Payment Management', Icons.payments_outlined),
    _Section('Reports', Icons.bar_chart_outlined),
    _Section('Settings', Icons.settings_outlined),
  ];

  static const _sidebarColor = Color(0xFF0A2342);
  static const _sidebarSelected = Color(0xFF1976D2);

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(authProvider).admin;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    ref.listen<int?>(openRoomsForHouseProvider, (_, next) {
      if (next != null) setState(() => _index = 2);
    });

    return Scaffold(
      body: Row(
        children: [
          // Blue sidebar
          Container(
            width: 240,
            color: _sidebarColor,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'School Accommodation',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
                const SizedBox(height: 2),
                const Text(
                  'ICU',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  admin?.fullName ?? '',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const Divider(color: Colors.white24),
                Expanded(
                  child: ListView.builder(
                    itemCount: _sections.length,
                    itemBuilder: (_, i) {
                      final s = _sections[i];
                      final selected = i == _index;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        child: Material(
                          color: selected
                              ? _sidebarSelected
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          child: ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            leading: Icon(s.icon,
                                color: selected
                                    ? Colors.white
                                    : Colors.white70,
                                size: 20),
                            title: Text(s.label,
                                style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: selected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13)),
                            onTap: () => setState(() => _index = i),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white24),
                // Theme toggle
                ListTile(
                  dense: true,
                  leading: Icon(
                    isDark ? Icons.light_mode : Icons.dark_mode,
                    color: Colors.white70,
                  ),
                  title: Text(
                    isDark ? 'Light mode' : 'Dark mode',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.logout, color: Colors.white70),
                  title: const Text('Logout',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  onTap: () => ref.read(authProvider.notifier).logout(),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          // Main content
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 56,
                  color: Theme.of(context).appBarTheme.backgroundColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Text(_sections[_index].label,
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      const Spacer(),
                      Text('Signed in as ${admin?.username ?? ''}',
                          style: const TextStyle(color: Colors.white70)),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: isDark ? 'Light mode' : 'Dark mode',
                        icon: Icon(
                          isDark ? Icons.light_mode : Icons.dark_mode,
                          color: Colors.white,
                        ),
                        onPressed: () =>
                            ref.read(themeModeProvider.notifier).toggle(),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _body(_index)),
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
