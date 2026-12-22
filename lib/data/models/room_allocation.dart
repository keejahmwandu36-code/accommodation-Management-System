class RoomAllocation {
  final int id;
  final int studentId;
  final int roomId;
  final String allocatedAt;
  final String? endedAt;
  final String? endedReason;

  const RoomAllocation({
    required this.id,
    required this.studentId,
    required this.roomId,
    required this.allocatedAt,
    this.endedAt,
    this.endedReason,
  });

  bool get isActive => endedAt == null;

  factory RoomAllocation.fromMap(Map<String, dynamic> m) => RoomAllocation(
        id: m['id'] as int,
        studentId: m['student_id'] as int,
        roomId: m['room_id'] as int,
        allocatedAt: m['allocated_at'] as String,
        endedAt: m['ended_at'] as String?,
        endedReason: m['ended_reason'] as String?,
      );
}

/// Joined row for display: allocation + student + room + house.
class AllocationView {
  final RoomAllocation allocation;
  final String studentCode;
  final String studentName;
  final String roomNumber;
  final String houseName;
  final int houseId;

  const AllocationView({
    required this.allocation,
    required this.studentCode,
    required this.studentName,
    required this.roomNumber,
    required this.houseName,
    required this.houseId,
  });
}
