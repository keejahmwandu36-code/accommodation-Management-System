import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/accommodation_period.dart';
import '../data/models/student.dart';
import '../data/repositories/period_repository.dart';

final periodRepositoryProvider = Provider((_) => PeriodRepository());

final periodsProvider = FutureProvider<List<AccommodationPeriod>>((ref) async {
  return ref.watch(periodRepositoryProvider).list();
});

final activePeriodProvider =
    FutureProvider<AccommodationPeriod?>((ref) async {
  return ref.watch(periodRepositoryProvider).active();
});

final accommodatedFullTimeProvider = FutureProvider<List<Student>>((ref) async {
  return ref.watch(periodRepositoryProvider).accommodatedFullTimeStudents();
});

final seasonTotalsProvider =
    FutureProvider.family<SeasonTotals, int>((ref, periodId) async {
  return ref.watch(periodRepositoryProvider).totalsForSeason(periodId);
});

final seasonHistoryProvider =
    FutureProvider.family<List<SeasonPaymentRow>, int>((ref, periodId) async {
  return ref.watch(periodRepositoryProvider).historyForSeason(periodId);
});
