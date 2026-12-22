import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/dashboard_repository.dart';
import '../../state/dashboard_provider.dart';
import '../../state/payment_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final unpaid = ref.watch(unpaidStudentsProvider);
    final activity = ref.watch(recentActivityProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dashboard',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // KPI cards
          stats.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: Colors.red)),
            data: (s) => Column(
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _StatCard('Students', '${s.totalStudents}', Icons.people),
                    _StatCard('Houses', '${s.totalHouses}', Icons.home_work),
                    _StatCard('Rooms', '${s.totalRooms}', Icons.meeting_room),
                    _StatCard('Total beds', '${s.totalBeds}', Icons.hotel),
                    _StatCard(
                        'Occupied beds', '${s.occupiedBeds}', Icons.person_pin,
                        color: Colors.green),
                    _StatCard('Available beds', '${s.availableBeds}',
                        Icons.event_seat,
                        color: Colors.blue),
                    _StatCard(
                        'Full rooms', '${s.fullyOccupiedRooms}', Icons.block,
                        color: Colors.red),
                    _StatCard(
                        'Paid', '${s.paidCount}', Icons.check_circle,
                        color: Colors.green),
                    _StatCard(
                        'Not paid', '${s.notPaidCount}', Icons.error_outline,
                        color: Colors.red),
                    _StatCard(
                        'Partially paid', '${s.partiallyPaidCount}',
                        Icons.pie_chart_outline,
                        color: Colors.orange),
                  ],
                ),
                const SizedBox(height: 16),
                _CurrentPeriodBanner(stats: s),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // STUDENTS WHO HAVE NOT PAID — prominent section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red),
                    SizedBox(width: 8),
                    Text('STUDENTS WHO HAVE NOT PAID',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red)),
                  ],
                ),
                const SizedBox(height: 12),
                unpaid.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (rows) => rows.isEmpty
                      ? const Text('No outstanding payments. Everything is paid.')
                      : _UnpaidTable(rows: rows),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Recent activity
          const Text('Recent administrative activity',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          activity.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (rows) => rows.isEmpty
                ? const Text('No recent activity.',
                    style: TextStyle(color: Colors.black54))
                : Card(
                    child: Column(
                      children: rows
                          .map((a) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.history,
                                    size: 18, color: Colors.black54),
                                title: Text('${a.action} — ${a.details ?? ''}'),
                                subtitle: Text(a.createdAt),
                              ))
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(this.label, this.value, this.icon,
      {this.color = Colors.green});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 100,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentPeriodBanner extends StatelessWidget {
  final DashboardStats stats;
  const _CurrentPeriodBanner({required this.stats});

  @override
  Widget build(BuildContext context) {
    if (stats.activePeriodName == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: const [
              Icon(Icons.event_busy, color: Colors.orange),
              SizedBox(width: 12),
              Expanded(
                  child: Text(
                      'No active accommodation period. Open one in "Three-Month Payments".')),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.event_available, color: Colors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current period: ${stats.activePeriodName}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                      '${stats.activePeriodStart ?? ''} → ${stats.activePeriodEnd ?? ''}'),
                ],
              ),
            ),
            Text('${stats.notPaidCount} NOT PAID',
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _UnpaidTable extends ConsumerWidget {
  final List<UnpaidStudentRow> rows;
  const _UnpaidTable({required this.rows});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(Colors.red.shade100),
        columns: const [
          DataColumn(label: Text('Student')),
          DataColumn(label: Text('Student ID')),
          DataColumn(label: Text('House')),
          DataColumn(label: Text('Room')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Period')),
          DataColumn(label: Text('Outstanding'), numeric: true),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Action')),
        ],
        rows: rows.map((r) {
          return DataRow(cells: [
            DataCell(Text(r.studentName)),
            DataCell(Text(r.studentCode)),
            DataCell(Text(r.houseName ?? '—')),
            DataCell(Text(r.roomNumber ?? '—')),
            DataCell(Text(r.category.replaceAll('_', ' '))),
            DataCell(Text(r.periodLabel)),
            DataCell(Text(r.outstanding.toStringAsFixed(2))),
            DataCell(_chip(r.status)),
            DataCell(IconButton(
              tooltip: 'Record payment',
              icon: const Icon(Icons.payments_outlined),
              onPressed: () => _record(context, ref, r),
            )),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _chip(String status) {
    MaterialColor color = status == 'PARTIALLY_PAID'
        ? Colors.orange
        : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(status.replaceAll('_', ' '),
          style: TextStyle(
              color: color.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 11)),
    );
  }

  Future<void> _record(
      BuildContext context, WidgetRef ref, UnpaidStudentRow r) async {
    final amountCtrl = TextEditingController(text: r.amountPaid.toStringAsFixed(2));
    final methodCtrl = TextEditingController(text: 'CASH');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record payment — ${r.studentName}'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Due: ${r.amountDue.toStringAsFixed(2)}'),
              Text('Outstanding: ${r.outstanding.toStringAsFixed(2)}'),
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
            paymentId: r.paymentId,
            amountPaid: amount,
            method: methodCtrl.text.trim(),
          );
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(unpaidStudentsProvider);
      ref.invalidate(paymentsProvider);
    }
  }
}
