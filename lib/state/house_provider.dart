import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/house.dart';
import '../data/repositories/house_repository.dart';

final houseRepositoryProvider = Provider((_) => HouseRepository());

/// Filter: null = all, 'MALE' = male houses only, 'FEMALE' = female only.
final houseGenderFilterProvider = StateProvider<String?>((_) => null);

final housesProvider = FutureProvider<List<HouseStats>>((ref) async {
  final f = ref.watch(houseGenderFilterProvider);
  return ref.watch(houseRepositoryProvider).listWithStats(genderFilter: f);
});

final selectedHouseIdProvider = StateProvider<int?>((_) => null);
final openRoomsForHouseProvider = StateProvider<int?>((_) => null);

/// Male houses only (dropdown for male students).
final maleHousesProvider = FutureProvider<List<House>>((ref) async {
  return ref.watch(houseRepositoryProvider).listByGender('MALE');
});

/// Female houses only (dropdown for female students).
final femaleHousesProvider = FutureProvider<List<House>>((ref) async {
  return ref.watch(houseRepositoryProvider).listByGender('FEMALE');
});

/// Houses not yet classified (for the admin "classify" prompt).
final unclassifiedHousesProvider = FutureProvider<List<House>>((ref) async {
  return ref.watch(houseRepositoryProvider).listUnclassified();
});
