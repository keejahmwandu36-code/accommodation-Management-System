import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/payment.dart';
import '../data/repositories/payment_repository.dart';

final paymentRepositoryProvider = Provider((_) => PaymentRepository());

class PaymentFilterState {
  final PaymentFilter filter;
  final int page;
  final int pageSize;

  const PaymentFilterState({
    this.filter = const PaymentFilter(),
    this.page = 0,
    this.pageSize = 25,
  });

  PaymentFilterState copyWith({
    PaymentFilter? filter,
    int? page,
  }) =>
      PaymentFilterState(
        filter: filter ?? this.filter,
        page: page ?? this.page,
        pageSize: pageSize,
      );
}

final paymentFilterStateProvider =
    StateProvider<PaymentFilterState>((_) => const PaymentFilterState());

/// Paginated payments — used by Payment Management screen.
final paymentsPageProvider =
    FutureProvider.autoDispose<PaymentPage>((ref) async {
  final s = ref.watch(paymentFilterStateProvider);
  return ref.watch(paymentRepositoryProvider).listPage(
        s.filter,
        limit: s.pageSize,
        offset: s.page * s.pageSize,
      );
});

/// Backwards-compatible alias — old screens may reference `paymentFilterProvider`
/// or `paymentsProvider`. These delegate to the new state.
final paymentFilterProvider =
    StateProvider<PaymentFilter>((_) => const PaymentFilter());

final paymentsProvider =
    FutureProvider.autoDispose<PaymentPage>((ref) async {
  final s = ref.watch(paymentFilterStateProvider);
  return ref.watch(paymentRepositoryProvider).listPage(
        s.filter,
        limit: s.pageSize,
        offset: s.page * s.pageSize,
      );
});
