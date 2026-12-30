class House {
  final int id;
  final String name;
  final String? code;
  final String? notes;
  final String? gender; // 'MALE' | 'FEMALE' | null (legacy)

  const House({
    required this.id,
    required this.name,
    this.code,
    this.notes,
    this.gender,
  });

  factory House.fromMap(Map<String, dynamic> m) => House(
        id: m['id'] as int,
        name: m['name'] as String,
        code: m['code'] as String?,
        notes: m['notes'] as String?,
        gender: m['gender'] as String?,
      );

  String get genderLabel {
    if (gender == 'MALE') return 'Male';
    if (gender == 'FEMALE') return 'Female';
    return 'Unclassified';
  }

  bool get isMale => gender == 'MALE';
  bool get isFemale => gender == 'FEMALE';
  bool get isClassified => gender != null;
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
