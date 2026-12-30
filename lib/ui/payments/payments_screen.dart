import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/payment.dart';
import '../../data/repositories/payment_repository.dart';
import '../../state/payment_provider.dart';
import '../widgets/ui_kit.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final cur = ref.read(paymentFilterStateProvider);
      ref.read(paymentFilterStateProvider.notifier).state =
          cur.copyWith(filter: cur.filter.copyWith(query: v), page: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(paymentFilterStateProvider);
    final page = ref.watch(paymentsPageProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Payment Management',
            subtitle: page.asData == null
                ? 'All payment records'
                : '${page.asData!.value.total} payments',
          ),
          const SizedBox(height: 20),
          SurfaceBox(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search student ID or name',
                    ),
                    onChanged: _onSearch,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String?>(
                  value: state.filter.category,
                  hint: const Text('All categories'),
                  items: const [
                    DropdownMenuItem(
                        value: null, child: Text('All categories')),
                    DropdownMenuItem(
                        value: 'THREE_MONTH_FIXED',
                        child: Text('Three-Month Fixed')),
                    DropdownMenuItem(
                        value: 'RESIDENTIAL_MONTHLY',
                        child: Text('Residential Monthly')),
                    DropdownMenuItem(
                        value: 'DAILY_ACCOMMODATION',
                        child: Text('Daily Accommodation')),
                  ],
                  onChanged: (v) {
                    final s = ref.read(paymentFilterStateProvider);
                    ref.read(paymentFilterStateProvider.notifier).state =
                        s.copyWith(
                      filter: v == null
                          ? s.filter.copyWith(clearCategory: true)
                          : s.filter.copyWith(category: v),
                      page: 0,
                    );
                  },
                ),
                const SizedBox(width: 12),
                DropdownButton<String?>(
                  value: state.filter.status,
                  hint: const Text('All statuses'),
                  items: const [
                    DropdownMenuItem(
                        value: null, child: Text('All statuses')),
                    DropdownMenuItem(value: 'PAID', child: Text('Paid')),
                    DropdownMenuItem(
                        value: 'NOT_PAID', child: Text('Not Paid')),
                    DropdownMenuItem(
                        value: 'PARTIALLY_PAID',
                        child: Text('Partially Paid')),
                  ],
                  onChanged: (v) {
                    final s = ref.read(paymentFilterStateProvider);
                    ref.read(paymentFilterStateProvider.notifier).state =
                        s.copyWith(
                      filter: v == null
                          ? s.filter.copyWith(clearStatus: true)
                          : s.filter.copyWith(status: v),
                      page: 0,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: page.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (p) => _PaymentsTable(page: p),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentsTable extends ConsumerWidget {
  final PaymentPage page;
  const _PaymentsTable({required this.page});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (page.items.isEmpty) {
      return const Center(
        child: Text('No payments match the filter.',
            style: TextStyle(color: AppTheme.textMuted)),
      );
    }

    final state = ref.watch(paymentFilterStateProvider);
    final totalPages =
        ((page.total + state.pageSize - 1) / state.pageSize).ceil().clamp(1, 99999);

    return Column(
      children: [
        Expanded(
          child: SurfaceBox(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(label: Text('Student')),
                    DataColumn(label: Text('ID')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Period')),
                    DataColumn(label: Text('Due'), numeric: true),
                    DataColumn(label: Text('Paid'), numeric: true),
                    DataColumn(label: Text('Outstanding'), numeric: true),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('')),
                  ],
                  rows: page.items.map((v) {
                    final p = v.payment;
                    return DataRow(cells: [
                      DataCell(Text(v.studentName,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(Text(v.studentCode)),
                      DataCell(Text(p.category.replaceAll('_', ' '))),
                      DataCell(Text(p.periodLabel ?? '—')),
                      DataCell(Text(p.amountDue.toStringAsFixed(2))),
                      DataCell(Text(p.amountPaid.toStringAsFixed(2))),
                      DataCell(Text(
                          p.outstanding.toStringAsFixed(2),
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.outstanding > 0
                                  ? AppTheme.notPaid
                                  : AppTheme.paid))),
                      DataCell(StatusBadge(p.status)),
                      DataCell(TextButton(
                        onPressed: () => _record(context, ref, v),
                        child: const Text('Record'),
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
                'Page ${state.page + 1} of $totalPages  ·  ${page.total} payments',
                style: const TextStyle(fontSize: 12)),
            const Spacer(),
            IconButton(
              onPressed: state.page == 0
                  ? null
                  : () {
                      ref.read(paymentFilterStateProvider.notifier).state =
                          state.copyWith(page: state.page - 1);
                    },
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: state.page + 1 >= totalPages
                  ? null
                  : () {
                      ref.read(paymentFilterStateProvider.notifier).state =
                          state.copyWith(page: state.page + 1);
                    },
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _record(
      BuildContext context, WidgetRef ref, PaymentView v) async {
    final amountCtrl =
        TextEditingController(text: v.payment.amountPaid.toStringAsFixed(2));
    final methodCtrl =
        TextEditingController(text: v.payment.paymentMethod ?? 'CASH');

    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Record payment — ${v.studentName}'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Due: ${v.payment.amountDue.toStringAsFixed(2)}'),
                Text(
                    'Outstanding: ${v.payment.outstanding.toStringAsFixed(2)}'),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Amount paid'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: methodCtrl,
                  decoration: const InputDecoration(labelText: 'Method'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      );

      if (ok == true) {
        final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
        await ref.read(paymentRepositoryProvider).recordPayment(
              paymentId: v.payment.id,
              amountPaid: amount,
              method: methodCtrl.text.trim(),
            );
        ref.invalidate(paymentsPageProvider);
      }
    } finally {
      amountCtrl.dispose();
      methodCtrl.dispose();
    }
  }
}
