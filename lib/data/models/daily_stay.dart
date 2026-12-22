class DailyStay {
  final int id;
  final int studentId;
  final int roomId;
  final String arrivalDate;
  final String departureDate;
  final double dailyRate;
  final int billableDays;
  final double totalAmount;
  final double amountPaid;
  final String createdAt;

  const DailyStay({
    required this.id,
    required this.studentId,
    required this.roomId,
    required this.arrivalDate,
    required this.departureDate,
    required this.dailyRate,
    required this.billableDays,
    required this.totalAmount,
    required this.amountPaid,
    required this.createdAt,
  });

  factory DailyStay.fromMap(Map<String, dynamic> m) => DailyStay(
        id: m['id'] as int,
        studentId: m['student_id'] as int,
        roomId: m['room_id'] as int,
        arrivalDate: m['arrival_date'] as String,
        departureDate: m['departure_date'] as String,
        dailyRate: (m['daily_rate'] as num).toDouble(),
        billableDays: m['billable_days'] as int,
        totalAmount: (m['total_amount'] as num).toDouble(),
        amountPaid: (m['amount_paid'] as num).toDouble(),
        createdAt: m['created_at'] as String,
      );
}

class DailyStayView {
  final DailyStay stay;
  final String studentCode;
  final String studentName;
  final String roomNumber;
  final String houseName;

  const DailyStayView({
    required this.stay,
    required this.studentCode,
    required this.studentName,
    required this.roomNumber,
    required this.houseName,
  });

  double get outstanding => stay.totalAmount - stay.amountPaid;
  String get status {
    if (stay.amountPaid >= stay.totalAmount && stay.totalAmount > 0) {
      return 'PAID';
    }
    if (stay.amountPaid > 0) return 'PARTIALLY_PAID';
    return 'NOT_PAID';
  }
}
