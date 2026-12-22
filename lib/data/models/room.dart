class Room {
  final int id;
  final int houseId;
  final String roomNumber;
  final int maxOccupants;

  const Room({
    required this.id,
    required this.houseId,
    required this.roomNumber,
    required this.maxOccupants,
  });

  factory Room.fromMap(Map<String, dynamic> m) => Room(
        id: m['id'] as int,
        houseId: m['house_id'] as int,
        roomNumber: m['room_number'] as String,
        maxOccupants: m['max_occupants'] as int,
      );
}

class RoomWithOccupancy {
  final Room room;
  final int occupied;

  const RoomWithOccupancy({required this.room, required this.occupied});

  int get available => room.maxOccupants - occupied;
  bool get isFull => occupied >= room.maxOccupants;
  String get statusLabel =>
      isFull ? 'FULL' : '$available SPACES AVAILABLE';
}
