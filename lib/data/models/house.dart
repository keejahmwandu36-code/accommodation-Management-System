class House {
  final int id;
  final String name;
  final String? code;
  final String? notes;

  const House({required this.id, required this.name, this.code, this.notes});

  factory House.fromMap(Map<String, dynamic> m) => House(
        id: m['id'] as int,
        name: m['name'] as String,
        code: m['code'] as String?,
        notes: m['notes'] as String?,
      );
}

class HouseStats {
  final House house;
  final int roomCount;
  final int totalBeds;
  final int occupiedBeds;

  const HouseStats({
    required this.house,
    required this.roomCount,
    required this.totalBeds,
    required this.occupiedBeds,
  });

  int get availableBeds => totalBeds - occupiedBeds;
}
