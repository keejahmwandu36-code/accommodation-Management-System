import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/house.dart';
import '../data/repositories/house_repository.dart';

final houseRepositoryProvider = Provider((_) => HouseRepository());

final housesProvider = FutureProvider<List<HouseStats>>((ref) async {
  return ref.watch(houseRepositoryProvider).listWithStats();
});

/// House currently "opened" for Room management.
final selectedHouseIdProvider = StateProvider<int?>((_) => null);

/// Set to a house id when the Houses screen wants to jump to Rooms.
final openRoomsForHouseProvider = StateProvider<int?>((_) => null);
