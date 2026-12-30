import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider((_) => DashboardRepository());

final dashboardStatsProvider =
    FutureProvider.autoDispose<DashboardStats>((ref) async {
  return ref.watch(dashboardRepositoryProvider).stats();
});

final unpaidStudentsProvider =
    FutureProvider.autoDispose<List<UnpaidStudentRow>>((ref) async {
  return ref.watch(dashboardRepositoryProvider).unpaidStudents(limit: 200);
});

final recentActivityProvider =
    FutureProvider.autoDispose<List<ActivityRow>>((ref) async {
  return ref.watch(dashboardRepositoryProvider).recentActivity(limit: 10);
});
