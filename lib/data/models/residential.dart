class ResidentialPeriod {
  final int id;
  final String name;
  final String startDate;
  final String endDate;
  final String status;

  const ResidentialPeriod({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  bool get isDraft => status == 'DRAFT';
  bool get isActive => status == 'ACTIVE';
  bool get isClosed => status == 'CLOSED';

  factory ResidentialPeriod.fromMap(Map<String, dynamic> m) => ResidentialPeriod(
        id: m['id'] as int,
        name: m['name'] as String,
        startDate: m['start_date'] as String,
        endDate: m['end_date'] as String,
        status: m['status'] as String,
      );
}

class ResidentialParticipantView {
  final int participantId;
  final int studentId;
  final String studentCode;
  final String studentName;
  final String category;
  final double feeDue;
  final int? paymentId;
  final double amountPaid;
  final String? paymentStatus;

  const ResidentialParticipantView({
    required this.participantId,
    required this.studentId,
    required this.studentCode,
    required this.studentName,
    required this.category,
    required this.feeDue,
    this.paymentId,
    this.amountPaid = 0,
    this.paymentStatus,
  });

  String get statusLabel => paymentStatus ?? 'NOT_PAID';
}
