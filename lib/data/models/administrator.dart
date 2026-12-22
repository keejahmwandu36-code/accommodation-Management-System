class Administrator {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final bool isActive;

  const Administrator({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.isActive,
  });

  factory Administrator.fromMap(Map<String, dynamic> m) => Administrator(
        id: m['id'] as int,
        username: m['username'] as String,
        fullName: m['full_name'] as String,
        role: m['role'] as String,
        isActive: (m['is_active'] as int) == 1,
      );
}
