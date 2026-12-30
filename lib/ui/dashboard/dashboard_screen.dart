import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../state/dashboard_provider.dart';
import '../../state/payment_provider.dart';
import '../widgets/ui_kit.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final unpaid = ref.watch(unpaidStudentsProvider);
    final activity = ref.watch(recentActivityProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Dashboard',
            subtitle: 'Overview of accommodation, occupancy and payments',
          ),
          const SizedBox(height: 24),

          // KPI grid
          stats.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e',
                style: const TextStyle(color: AppTheme.notPaid)),
            data: (s) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(builder: (context, c) {
                  final w = c.maxWidth;
                  final cols = w >= 1320
                      ? 5
                      : w >= 1000
                          ? 4
                          : w >= 720
                              ? 3
                              : 2;
                  final spacing = 16.0;
                  final itemW = (w - spacing * (cols - 1)) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Total Students',
                            value: '${s.totalStudents}',
                            icon: Icons.groups_outlined,
                            accent: AppTheme.blue,
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Houses',
                            value: '${s.totalHouses}',
                            icon: Icons.home_work_outlined,
                            accent: const Color(0xFF7C3AED),
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Rooms',
                            value: '${s.totalRooms}',
                            icon: Icons.meeting_room_outlined,
                            accent: const Color(0xFF0891B2),
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Total Beds',
                            value: '${s.totalBeds}',
                            icon: Icons.bed_outlined,
                            accent: const Color(0xFF475569),
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Occupied Beds',
                            value: '${s.occupiedBeds}',
                            icon: Icons.person_pin_circle_outlined,
                            accent: AppTheme.paid,
                            hint: '${s.availableBeds} available',
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Full Rooms',
                            value: '${s.fullyOccupiedRooms}',
                            icon: Icons.block_outlined,
                            accent: const Color(0xFF9333EA),
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Paid',
                            value: '${s.paidCount}',
                            icon: Icons.check_circle_outline,
                            accent: AppTheme.paid,
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Not Paid',
                            value: '${s.notPaidCount}',
                            icon: Icons.error_outline,
                            accent: AppTheme.notPaid,
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Partially Paid',
                            value: '${s.partiallyPaidCount}',
                            icon: Icons.timelapse_outlined,
                            accent: AppTheme.partial,
                          )),
                      SizedBox(
                          width: itemW,
                          child: KpiCard(
                            label: 'Available Beds',
                            value: '${s.availableBeds}',
                            icon: Icons.event_seat_outlined,
                            accent: const Color(0xFF0284C7),
                          )),
                    ],
                  );
                }),
                const SizedBox(height: 20),
                _CurrentPeriodBanner(stats: s),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Unpaid students table
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF111C2E)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF22324A)
                    : AppTheme.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF22324A)
                            : AppTheme.border,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.notPaidBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.notPaid, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STUDENTS WHO HAVE NOT PAID',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.notPaid,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Outstanding accommodation payments requiring follow-up',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                unpaid.when(
                  loading: () =>
                      const Padding(
                          padding: EdgeInsets.all(24),
                          child: LinearProgressIndicator()),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Error: $e'),
                  ),
                  data: (rows) => rows.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No outstanding payments. All paid.'),
                        )
                      : _UnpaidTable(rows: rows),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Recent activity
          const PageHeader(title: 'Recent Administrative Activity'),
          const SizedBox(height: 12),
          activity.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (rows) => rows.isEmpty
                ? const Text('No recent activity.',
                    style: TextStyle(color: AppTheme.textMuted))
                : Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF111C2E)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF22324A)
                            : AppTheme.border,
                      ),
                    ),
                    child: Column(
                      children: List.generate(rows.length, (i) {
                        final a = rows[i];
                        return Column(
                          children: [
                            ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 4),
                              leading: const Icon(Icons.history,
                                  size: 18, color: AppTheme.textMuted),
                              title: Text(
                                a.action.replaceAll('_', ' '),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              subtitle: Text(
                                a.details ?? '',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                a.createdAt.replaceFirst('T', ' ').split('.').first,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            if (i < rows.length - 1)
                              const Divider(height: 1),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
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
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.partialBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFED7AA)),
        ),
        child: const Row(
          children: [
            Icon(Icons.event_busy, color: AppTheme.partial, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'No active accommodation period. Open one in "Three-Month Payments".',
                style: TextStyle(
                    color: AppTheme.partial, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.blueSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available, color: AppTheme.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current period: ${stats.activePeriodName}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.blue,
                      fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stats.activePeriodStart ?? ''} → ${stats.activePeriodEnd ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.notPaidBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${stats.notPaidCount} NOT PAID',
              style: const TextStyle(
                color: AppTheme.notPaid,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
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
      child: ConstrainedBox(
        constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width - 320),
        child: DataTable(
          columnSpacing: 24,
          columns: const [
            DataColumn(label: Text('Student')),
            DataColumn(label: Text('Student ID')),
            DataColumn(label: Text('House')),
            DataColumn(label: Text('Room')),
            DataColumn(label: Text('Category')),
            DataColumn(label: Text('Period')),
            DataColumn(label: Text('Outstanding'), numeric: true),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('')),
          ],
          rows: rows.map((r) {
            return DataRow(cells: [
              DataCell(Text(r.studentName,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(Text(r.studentCode)),
              DataCell(Text(r.houseName ?? '—')),
              DataCell(Text(r.roomNumber ?? '—')),
              DataCell(Text(r.category.replaceAll('_', ' '))),
              DataCell(Text(r.periodLabel)),
              DataCell(Text(r.outstanding.toStringAsFixed(2),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppTheme.notPaid))),
              DataCell(StatusBadge(r.status)),
              DataCell(
                TextButton(
                  onPressed: () => _record(context, ref, r),
                  child: const Text('Record'),
                ),
              ),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _record(
      BuildContext context, WidgetRef ref, UnpaidStudentRow r) async {
    final amountCtrl =
        TextEditingController(text: r.amountPaid.toStringAsFixed(2));
    final methodCtrl = TextEditingController(text: 'CASH');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record payment — ${r.studentName}'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kv('Amount due', r.amountDue.toStringAsFixed(2)),
              _kv('Outstanding', r.outstanding.toStringAsFixed(2)),
              const SizedBox(height: 14),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount paid'),
              ),
              const SizedBox(height: 12),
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
              child: const Text('Save Payment')),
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

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(k)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
