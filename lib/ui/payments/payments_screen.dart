import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/payment.dart';
import '../../data/repositories/payment_repository.dart';
import '../../state/payment_provider.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(paymentFilterProvider);
    final payments = ref.watch(paymentsProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Management',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search student ID or name',
                  ),
                  onChanged: (v) => ref
                      .read(paymentFilterProvider.notifier)
                      .update((f) => f.copyWith(query: v)),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String?>(
                value: filter.category,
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
                onChanged: (v) => ref
                    .read(paymentFilterProvider.notifier)
                    .update((f) => v == null
                        ? f.copyWith(clearCategory: true)
                        : f.copyWith(category: v)),
              ),
              const SizedBox(width: 12),
              DropdownButton<String?>(
                value: filter.status,
                hint: const Text('All statuses'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All statuses')),
                  DropdownMenuItem(value: 'PAID', child: Text('Paid')),
                  DropdownMenuItem(
                      value: 'NOT_PAID', child: Text('Not Paid')),
                  DropdownMenuItem(
                      value: 'PARTIALLY_PAID',
                      child: Text('Partially Paid')),
                ],
                onChanged: (v) => ref
                    .read(paymentFilterProvider.notifier)
                    .update((f) => v == null
                        ? f.copyWith(clearStatus: true)
                        : f.copyWith(status: v)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: payments.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) => list.isEmpty
                  ? const Center(child: Text('No payments match the filter.'))
                  : _PaymentsTable(list: list),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentsTable extends ConsumerWidget {
  final List<PaymentView> list;
  const _PaymentsTable({required this.list});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Student')),
              DataColumn(label: Text('ID')),
              DataColumn(label: Text('Category')),
              DataColumn(label: Text('Period')),
              DataColumn(label: Text('Due'), numeric: true),
              DataColumn(label: Text('Paid'), numeric: true),
              DataColumn(label: Text('Outstanding'), numeric: true),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: list.map((v) {
              final p = v.payment;
              return DataRow(cells: [
                DataCell(Text(v.studentName)),
                DataCell(Text(v.studentCode)),
                DataCell(Text(p.category.replaceAll('_', ' '))),
                DataCell(Text(p.periodLabel ?? '—')),
                DataCell(Text(p.amountDue.toStringAsFixed(2))),
                DataCell(Text(p.amountPaid.toStringAsFixed(2))),
                DataCell(Text(p.outstanding.toStringAsFixed(2))),
                DataCell(_chip(p.status)),
                DataCell(IconButton(
                  tooltip: 'Record payment',
                  icon: const Icon(Icons.payments_outlined),
                  onPressed: () => _record(context, ref, v),
                )),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _chip(String status) {
    MaterialColor color;
    switch (status) {
      case 'PAID':
        color = Colors.green;
        break;
      case 'PARTIALLY_PAID':
        color = Colors.orange;
        break;
      default:
        color = Colors.red;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(status.replaceAll('_', ' '),
          style: TextStyle(
              color: color.shade700, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }

  Future<void> _record(
      BuildContext context, WidgetRef ref, PaymentView v) async {
    final amountCtrl =
        TextEditingController(text: v.payment.amountPaid.toStringAsFixed(2));
    final methodCtrl =
        TextEditingController(text: v.payment.paymentMethod ?? 'CASH');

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
              Text('Outstanding: ${v.payment.outstanding.toStringAsFixed(2)}'),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount paid'),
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
      ref.invalidate(paymentsProvider);
    }
  }
}
