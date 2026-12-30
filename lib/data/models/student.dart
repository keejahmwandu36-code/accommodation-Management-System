class Student {
  final int id;
  final String studentId;
  final String fullName;
  final String? gender; // 'MALE' | 'FEMALE' | null
  final String? phone;
  final String category; // FULL_TIME | DISTANCE
  final String registrationDate;
  final String accommodationStatus; // ACCOMMODATED | NOT_ACCOMMODATED
  final bool isActive;

  const Student({
    required this.id,
    required this.studentId,
    required this.fullName,
    this.gender,
    this.phone,
    required this.category,
    required this.registrationDate,
    required this.accommodationStatus,
    required this.isActive,
  });

  factory Student.fromMap(Map<String, dynamic> m) => Student(
        id: m['id'] as int,
        studentId: m['student_id'] as String,
        fullName: m['full_name'] as String,
        gender: m['gender'] as String?,
        phone: m['phone'] as String?,
        category: m['category'] as String,
        registrationDate: m['registration_date'] as String,
        accommodationStatus: m['accommodation_status'] as String,
        isActive: (m['is_active'] as int) == 1,
      );

  String get categoryLabel =>
      category == 'FULL_TIME' ? 'Full-time' : 'Distance';

  String get accommodationLabel =>
      accommodationStatus == 'ACCOMMODATED' ? 'Accommodated' : 'Not accommodated';

  String get genderLabel {
    if (gender == 'MALE') return 'Male';
    if (gender == 'FEMALE') return 'Female';
    return 'Not recorded';
  }

  bool get isMale => gender == 'MALE';
  bool get isFemale => gender == 'FEMALE';
  bool get isClassified => gender != null;
}
