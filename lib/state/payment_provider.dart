import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/payment.dart';
import '../data/repositories/payment_repository.dart';

final paymentRepositoryProvider = Provider((_) => PaymentRepository());

final paymentFilterProvider =
    StateProvider<PaymentFilter>((_) => const PaymentFilter());

final paymentsProvider = FutureProvider<List<PaymentView>>((ref) async {
  final f = ref.watch(paymentFilterProvider);
  return ref.watch(paymentRepositoryProvider).list(f);
});
