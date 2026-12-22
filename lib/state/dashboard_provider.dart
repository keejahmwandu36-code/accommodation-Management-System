import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider((_) => DashboardRepository());

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  return ref.watch(dashboardRepositoryProvider).stats();
});

final unpaidStudentsProvider =
    FutureProvider<List<UnpaidStudentRow>>((ref) async {
  return ref.watch(dashboardRepositoryProvider).unpaidStudents();
});

final recentActivityProvider = FutureProvider<List<ActivityRow>>((ref) async {
  return ref.watch(dashboardRepositoryProvider).recentActivity();
});
