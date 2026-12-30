class AccommodationPeriod {
  final int id;
  final String name;
  final String startDate;
  final String endDate;
  final String status; // DRAFT | ACTIVE | CLOSED
  final String? closedAt;

  const AccommodationPeriod({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
    this.closedAt,
  });

  bool get isDraft => status == 'DRAFT';
  bool get isActive => status == 'ACTIVE';
  bool get isClosed => status == 'CLOSED';

  factory AccommodationPeriod.fromMap(Map<String, dynamic> m) =>
      AccommodationPeriod(
        id: m['id'] as int,
        name: m['name'] as String,
        startDate: m['start_date'] as String,
        endDate: m['end_date'] as String,
        status: m['status'] as String,
        closedAt: m['closed_at'] as String?,
      );
}
