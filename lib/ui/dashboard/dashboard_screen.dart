import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../state/dashboard_provider.dart';
import '../../state/navigation_provider.dart';
import '../../state/payment_provider.dart';
import '../widgets/ui_kit.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final houses = ref.watch(housesOverviewProvider);
    final alerts = ref.watch(roomAlertsProvider);
    final trends = ref.watch(paymentTrendsProvider);
    final unpaid = ref.watch(unpaidStudentsProvider);
    final activity = ref.watch(recentActivityProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Dashboard',
            subtitle: 'Live overview of students, accommodation and payments',
          ),
          const SizedBox(height: 20),

          // --- Quick actions ---
          _QuickActions(),
          const SizedBox(height: 20),

          // --- Statistics grid ---
          stats.when(
            loading: () => const _BoxLoader(height: 300),
            error: (e, _) => _ErrorBox(message: '$e'),
            data: (s) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatGrid(stats: s),
                const SizedBox(height: 20),
                _PaymentOverview(stats: s),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // --- Charts row ---
          LayoutBuilder(builder: (context, c) {
            final isWide = c.maxWidth >= 1100;
            final genderCard = _GenderChart(houses: houses);
            final trendCard = _PaymentTrendChart(trends: trends);
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: genderCard),
                  const SizedBox(width: 16),
                  Expanded(child: trendCard),
                ],
              );
            }
            return Column(
              children: [
                genderCard,
                const SizedBox(height: 16),
                trendCard,
              ],
            );
          }),

          const SizedBox(height: 20),

          // --- Alerts ---
          _AlertsPanel(
            alerts: alerts,
            stats: stats.asData?.value,
          ),

          const SizedBox(height: 20),

          // --- Unpaid students ---
          _UnpaidPanel(unpaid: unpaid, stats: stats.asData?.value),

          const SizedBox(height: 20),

          // --- Recent activity ---
          _ActivityPanel(activity: activity),
        ],
      ),
    );
  }
}

class _BoxLoader extends StatelessWidget {
  final double height;
  const _BoxLoader({required this.height});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.notPaidBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.notPaid),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: AppTheme.notPaid, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Quick actions
/// -------------------------------------------------------------
class _QuickActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = [
      _QA('Register Student', Icons.person_add_alt_1, 3),
      _QA('Manage Houses', Icons.home_work_outlined, 1),
      _QA('Manage Rooms', Icons.meeting_room_outlined, 2),
      _QA('Allocate Room', Icons.assignment_ind_outlined, 4),
      _QA('Record Payment', Icons.payments_outlined, 8),
      _QA('Payment History', Icons.event_repeat_outlined, 5),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: actions.map((a) {
        return SizedBox(
          width: 190,
          height: 64,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => ref.read(shellIndexProvider.notifier).state = a.index,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF111C2E)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF22324A)
                        : AppTheme.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(a.icon, color: AppTheme.blue, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(a.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _QA {
  final String label;
  final IconData icon;
  final int index;
  _QA(this.label, this.icon, this.index);
}

/// -------------------------------------------------------------
/// Statistics grid
/// -------------------------------------------------------------
class _StatGrid extends StatelessWidget {
  final DashboardStats stats;
  const _StatGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      KpiCard(
        label: 'Total Students',
        value: '${stats.totalStudents}',
        icon: Icons.groups_outlined,
        accent: AppTheme.blue,
      ),
      KpiCard(
        label: 'Houses',
        value: '${stats.totalHouses}',
        icon: Icons.home_work_outlined,
        accent: const Color(0xFF7C3AED),
      ),
      KpiCard(
        label: 'Rooms',
        value: '${stats.totalRooms}',
        icon: Icons.meeting_room_outlined,
        accent: const Color(0xFF0891B2),
      ),
      KpiCard(
        label: 'Occupied Rooms',
        value: '${stats.fullyOccupiedRooms}',
        icon: Icons.block_outlined,
        accent: const Color(0xFF9333EA),
        hint: 'full rooms',
      ),
      KpiCard(
        label: 'Available Spaces',
        value: '${stats.availableBeds}',
        icon: Icons.event_seat_outlined,
        accent: AppTheme.paid,
        hint: '${stats.occupiedBeds} of ${stats.totalBeds} occupied',
      ),
      KpiCard(
        label: 'Accommodated',
        value: '${stats.occupiedBeds}',
        icon: Icons.person_pin_circle_outlined,
        accent: const Color(0xFF0284C7),
      ),
    ];
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final cols = w >= 1300
          ? 6
          : w >= 1000
              ? 4
              : w >= 700
                  ? 3
                  : 2;
      final spacing = 16.0;
      final itemW = (w - spacing * (cols - 1)) / cols;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: items.map((it) => SizedBox(width: itemW, child: it)).toList(),
      );
    });
  }
}

/// -------------------------------------------------------------
/// Payment overview
/// -------------------------------------------------------------
class _PaymentOverview extends StatelessWidget {
  final DashboardStats stats;
  const _PaymentOverview({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats.paidCount + stats.partiallyPaidCount + stats.notPaidCount;
    final paidPct = total == 0 ? 0.0 : stats.paidCount / total * 100;
    final partialPct = total == 0 ? 0.0 : stats.partiallyPaidCount / total * 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF111C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF22324A)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Payment Overview',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const Spacer(),
              if (stats.activePeriodName != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.paidBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.play_circle,
                          color: AppTheme.paid, size: 14),
                      const SizedBox(width: 4),
                      Text(
                          '${stats.activePeriodName}  ·  ${stats.activePeriodStart ?? ''} → ${stats.activePeriodEnd ?? ''}',
                          style: const TextStyle(
                              color: AppTheme.paid,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PayStat('Paid',
                    '${stats.paidCount}', AppTheme.paid, AppTheme.paidBg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PayStat(
                    'Partially Paid',
                    '${stats.partiallyPaidCount}',
                    AppTheme.partial,
                    AppTheme.partialBg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PayStat('Not Paid',
                    '${stats.notPaidCount}', AppTheme.notPaid, AppTheme.notPaidBg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PayStat('Total',
                    '$total', AppTheme.blue, AppTheme.blueSoft),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  Expanded(
                    flex: (paidPct * 100).round(),
                    child: Container(color: AppTheme.paid),
                  ),
                  Expanded(
                    flex: (partialPct * 100).round(),
                    child: Container(color: AppTheme.partial),
                  ),
                  Expanded(
                    flex: ((100 - paidPct - partialPct) * 100).round().clamp(0, 100000),
                    child: Container(color: AppTheme.notPaid.withOpacity(0.4)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Payment completion: ${paidPct.toStringAsFixed(1)}% '
            '· ${stats.paidCount} paid / ${stats.notPaidCount} not paid',
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PayStat extends StatelessWidget {
  final String label;
  final String value;
  final Color fg;
  final Color bg;
  const _PayStat(this.label, this.value, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Gender chart
/// -------------------------------------------------------------
class _GenderChart extends ConsumerWidget {
  final AsyncValue<List<HouseOverview>> houses;
  const _GenderChart({required this.houses});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF111C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF22324A)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Accommodation by Gender',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          houses.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (list) {
              if (list.isEmpty) {
                return const Text('No houses yet.',
                    style: TextStyle(color: AppTheme.textMuted));
              }
              final male = list.where((h) => h.gender == 'MALE').toList();
              final female = list.where((h) => h.gender == 'FEMALE').toList();
              final unclassified =
                  list.where((h) => h.gender == null).toList();
              return Column(
                children: [
                  _GenderBar(
                      label: 'Male houses',
                      count: male.length,
                      total: list.length,
                      color: AppTheme.blue),
                  const SizedBox(height: 8),
                  _GenderBar(
                      label: 'Female houses',
                      count: female.length,
                      total: list.length,
                      color: const Color(0xFFDB2777)),
                  if (unclassified.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _GenderBar(
                        label: 'Unclassified',
                        count: unclassified.length,
                        total: list.length,
                        color: AppTheme.partial),
                  ],
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  ...list.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _HouseRow(house: h),
                      )),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GenderBar extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;
  const _GenderBar(
      {required this.label,
      required this.count,
      required this.total,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              backgroundColor: color.withOpacity(0.1),
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('$count',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _HouseRow extends StatelessWidget {
  final HouseOverview house;
  const _HouseRow({required this.house});

  @override
  Widget build(BuildContext context) {
    final isMale = house.gender == 'MALE';
    final color = isMale
        ? AppTheme.blue
        : house.gender == 'FEMALE'
            ? const Color(0xFFDB2777)
            : AppTheme.partial;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(house.name,
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
        Text('${house.roomCount} rooms · ${house.occupiedBeds}/${house.totalBeds}',
            style: const TextStyle(
                fontSize: 12, color: AppTheme.textMuted)),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: house.fillRatio.clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppTheme.border,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// -------------------------------------------------------------
/// Payment trend chart
/// -------------------------------------------------------------
class _PaymentTrendChart extends StatelessWidget {
  final AsyncValue<List<SeasonTrend>> trends;
  const _PaymentTrendChart({required this.trends});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF111C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF22324A)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Trends by Season',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          trends.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (list) {
              if (list.isEmpty) {
                return const Text('No payment history yet.',
                    style: TextStyle(color: AppTheme.textMuted));
              }
              final maxDue = list
                  .map((t) => t.totalDue)
                  .fold<double>(0, (a, b) => a > b ? a : b);
              return Column(
                children: list.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 140,
                          child: Text(t.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                height: 20,
                                decoration: BoxDecoration(
                                  color: AppTheme.border,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              FractionallySizedBox(
                                widthFactor:
                                    maxDue == 0 ? 0 : t.totalPaid / maxDue,
                                child: Container(
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: AppTheme.paid,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 50,
                          child: Text(
                              '${t.completionPct.toStringAsFixed(0)}%',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Alerts panel
/// -------------------------------------------------------------
class _AlertsPanel extends StatelessWidget {
  final AsyncValue<List<RoomAlert>> alerts;
  final DashboardStats? stats;
  const _AlertsPanel({required this.alerts, this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF111C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF22324A)
                : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Alerts',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              if (stats != null && stats!.notPaidCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.notPaidBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${stats!.notPaidCount} unpaid students',
                      style: const TextStyle(
                          color: AppTheme.notPaid,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          alerts.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (list) {
              if (list.isEmpty) {
                return const Text(
                    'No full or near-full rooms. Everything is under control.',
                    style: TextStyle(color: AppTheme.textMuted));
              }
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: list.map((a) {
                  final full = a.status == 'FULL';
                  final color = full ? AppTheme.notPaid : AppTheme.partial;
                  final bg = full ? AppTheme.notPaidBg : AppTheme.partialBg;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                            full
                                ? Icons.block
                                : Icons.warning_amber_rounded,
                            size: 16,
                            color: color),
                        const SizedBox(width: 8),
                        Text(
                            '${a.houseName} / ${a.roomNumber}  ·  ${a.occupied}/${a.maxOccupants}  ${full ? 'FULL' : 'NEAR FULL'}',
                            style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Unpaid students panel
/// -------------------------------------------------------------
class _UnpaidPanel extends ConsumerWidget {
  final AsyncValue<List<UnpaidStudentRow>> unpaid;
  final DashboardStats? stats;
  const _UnpaidPanel({required this.unpaid, this.stats});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF111C2E)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF22324A)
                : AppTheme.border),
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
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('STUDENTS WHO HAVE NOT PAID',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.notPaid)),
                      SizedBox(height: 2),
                      Text('Outstanding accommodation payments',
                          style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(shellIndexProvider.notifier).state = 8,
                  child: const Text('View all'),
                ),
              ],
            ),
          ),
          unpaid.when(
            loading: () => const _BoxLoader(height: 120),
            error: (e, _) => Padding(
                padding: const EdgeInsets.all(20), child: Text('Error: $e')),
            data: (rows) => rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No outstanding payments. All paid.'),
                  )
                : _UnpaidMini(rows: rows.take(20).toList()),
          ),
        ],
      ),
    );
  }
}

class _UnpaidMini extends StatelessWidget {
  final List<UnpaidStudentRow> rows;
  const _UnpaidMini({required this.rows});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 20,
        columns: const [
          DataColumn(label: Text('Student')),
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('House')),
          DataColumn(label: Text('Room')),
          DataColumn(label: Text('Period')),
          DataColumn(label: Text('Outstanding'), numeric: true),
          DataColumn(label: Text('Status')),
        ],
        rows: rows.map((r) {
          return DataRow(cells: [
            DataCell(Text(r.studentName,
                style: const TextStyle(fontWeight: FontWeight.w600))),
            DataCell(Text(r.studentCode)),
            DataCell(Text(r.houseName ?? '—')),
            DataCell(Text(r.roomNumber ?? '—')),
            DataCell(Text(r.periodLabel)),
            DataCell(Text(r.outstanding.toStringAsFixed(2),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppTheme.notPaid))),
            DataCell(StatusBadge(r.status)),
          ]);
        }).toList(),
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Recent activity panel
/// -------------------------------------------------------------
class _ActivityPanel extends StatelessWidget {
  final AsyncValue<List<ActivityRow>> activity;
  const _ActivityPanel({required this.activity});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(title: 'Recent Administrative Activity'),
        const SizedBox(height: 12),
        activity.when(
          loading: () => const _BoxLoader(height: 100),
          error: (e, _) => _ErrorBox(message: '$e'),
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
                            : AppTheme.border),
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
                            subtitle: Text(a.details ?? '',
                                style: const TextStyle(fontSize: 12)),
                            trailing: Text(
                              a.createdAt
                                  .replaceFirst('T', ' ')
                                  .split('.')
                                  .first,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          if (i < rows.length - 1) const Divider(height: 1),
                        ],
                      );
                    }),
                  ),
                ),
        ),
      ],
    );
  }
}
