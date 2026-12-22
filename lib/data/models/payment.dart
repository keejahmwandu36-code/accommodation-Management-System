class Payment {
  final int id;
  final int studentId;
  final String category;
  final int? periodId;
  final int? residentialId;
  final int? dailyStayId;
  final String? periodLabel;
  final double amountDue;
  final double amountPaid;
  final String? paymentDate;
  final String? paymentMethod;
  final String status; // PAID | NOT_PAID | PARTIALLY_PAID
  final String createdAt;
  final String updatedAt;

  const Payment({
    required this.id,
    required this.studentId,
    required this.category,
    this.periodId,
    this.residentialId,
    this.dailyStayId,
    this.periodLabel,
    required this.amountDue,
    required this.amountPaid,
    this.paymentDate,
    this.paymentMethod,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  double get outstanding => amountDue - amountPaid;

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        id: m['id'] as int,
        studentId: m['student_id'] as int,
        category: m['category'] as String,
        periodId: m['period_id'] as int?,
        residentialId: m['residential_id'] as int?,
        dailyStayId: m['daily_stay_id'] as int?,
        periodLabel: m['period_label'] as String?,
        amountDue: (m['amount_due'] as num).toDouble(),
        amountPaid: (m['amount_paid'] as num).toDouble(),
        paymentDate: m['payment_date'] as String?,
        paymentMethod: m['payment_method'] as String?,
        status: m['status'] as String,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );
}

class PaymentView {
  final Payment payment;
  final String studentCode;
  final String studentName;
  final String? houseName;
  final String? roomNumber;

  const PaymentView({
    required this.payment,
    required this.studentCode,
    required this.studentName,
    this.houseName,
    this.roomNumber,
  });
}
