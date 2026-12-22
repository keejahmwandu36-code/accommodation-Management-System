import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/residential.dart';
import '../data/repositories/residential_repository.dart';

final residentialRepositoryProvider = Provider((_) => ResidentialRepository());

final residentialPeriodsProvider =
    FutureProvider<List<ResidentialPeriod>>((ref) async {
  return ref.watch(residentialRepositoryProvider).listPeriods();
});

final residentialParticipantsProvider =
    FutureProvider.family<List<ResidentialParticipantView>, int>((ref, periodId) async {
  return ref.watch(residentialRepositoryProvider).participants(periodId);
});
