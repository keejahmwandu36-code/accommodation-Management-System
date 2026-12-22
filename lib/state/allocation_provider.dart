import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/room_allocation.dart';
import '../data/repositories/allocation_repository.dart';

final allocationRepositoryProvider = Provider((_) => AllocationRepository());

final activeAllocationsProvider = FutureProvider<List<AllocationView>>((ref) async {
  return ref.watch(allocationRepositoryProvider).listActive();
});

final allocationHistoryProvider = FutureProvider<List<AllocationView>>((ref) async {
  return ref.watch(allocationRepositoryProvider).listHistory();
});
