import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/house.dart';
import '../data/models/room.dart';
import '../data/repositories/room_repository.dart';
import 'house_provider.dart';

final roomRepositoryProvider = Provider((_) => RoomRepository());

final roomsByHouseProvider =
    FutureProvider.family<List<RoomWithOccupancy>, int>((ref, houseId) async {
  return ref.watch(roomRepositoryProvider).listByHouse(houseId);
});

/// All rooms (used by allocation screen in later batch).
final allRoomsProvider = FutureProvider<List<RoomWithOccupancy>>((ref) async {
  return ref.watch(roomRepositoryProvider).listAll();
});

/// Convenience: list with house name joined.
final selectedHouseProvider = Provider<HouseStats?>((ref) {
  final id = ref.watch(selectedHouseIdProvider);
  if (id == null) return null;
  final list = ref.watch(housesProvider).asData?.value ?? const [];
  for (final h in list) {
    if (h.house.id == id) return h;
  }
  return null;
});
