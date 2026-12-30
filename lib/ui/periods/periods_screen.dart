import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/accommodation_period.dart';
import '../../data/repositories/period_repository.dart';
import '../../state/period_provider.dart';
import '../widgets/ui_kit.dart';

class PeriodsScreen extends ConsumerStatefulWidget {
  const PeriodsScreen({super.key});

  @override
  ConsumerState<PeriodsScreen> createState() => _PeriodsScreenState();
}

class _PeriodsScreenState extends ConsumerState<PeriodsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Three-Month Payments',
            subtitle: 'Payment seasons, obligations and historical records',
            actions: [
              FilledButton.icon(
                onPressed: () => _createDialog(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Create Season'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _ActiveSeasonDashboard(),
          const SizedBox(height: 20),
          Expanded(
            child: Column(
              children: [
                TabBar(
                  controller: _tabs,
                  tabs: const [
                    Tab(text: 'Seasons'),
                    Tab(text: 'Payment History'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: const [_SeasonsTab(), _PaymentHistoryTab()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createDialog(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final start = TextEditingController(
        text: DateTime.now().toIso8601String().split('T').first);
    final end = TextEditingController();
    String? error;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Create Payment Season'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                      labelText: 'Season name (e.g. January – March 2027) *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: start,
                  decoration: const InputDecoration(
                      labelText: 'Start date (YYYY-MM-DD) *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: end,
                  decoration: const InputDecoration(
                      labelText: 'End date (YYYY-MM-DD) *'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!,
                      style: const TextStyle(color: AppTheme.notPaid)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty ||
                    start.text.trim().isEmpty ||
                    end.text.trim().isEmpty) {
                  setLocal(() => error = 'All fields are required.');
                  return;
                }
                try {
                  await ref.read(periodRepositoryProvider).create(
                        name.text,
                        start.text.trim(),
                        end.text.trim(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setLocal(() =>
                      error = e.toString().replaceFirst('Exception: ', ''));
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      ref.invalidate(periodsProvider);
      ref.invalidate(activePeriodProvider);
    }
  }
}

class _ActiveSeasonDashboard extends ConsumerWidget {
  const _ActiveSeasonDashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activePeriodProvider);
    return active.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (period) {
        if (period == null) {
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
                    'No active season. Create one or open a DRAFT season from the Seasons tab.',
                    style: TextStyle(
                        color: AppTheme.partial,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        }
        final totals = ref.watch(seasonTotalsProvider(period.id));
        return totals.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Error: $e'),
          data: (t) => Container(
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.paidBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_circle,
                              color: AppTheme.paid, size: 14),
                          SizedBox(width: 4),
                          Text('ACTIVE',
                              style: TextStyle(
                                  color: AppTheme.paid,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(period.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 12),
                    Text('${period.startDate} → ${period.endDate}',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _DashStat('Expected', '${t.expected}',
                        Icons.people_outline, AppTheme.blue),
                    _DashStat('Paid', '${t.paid}',
                        Icons.check_circle_outline, AppTheme.paid),
                    _DashStat('Partially Paid', '${t.partiallyPaid}',
                        Icons.timelapse, AppTheme.partial),
                    _DashStat('Unpaid', '${t.notPaid}',
                        Icons.error_outline, AppTheme.notPaid),
                    _DashStat('Total Due', t.totalDue.toStringAsFixed(2),
                        Icons.money, AppTheme.blue),
                    _DashStat('Collected', t.totalPaid.toStringAsFixed(2),
                        Icons.savings, AppTheme.paid),
                    _DashStat('Outstanding',
                        t.totalOutstanding.toStringAsFixed(2),
                        Icons.warning_amber, AppTheme.notPaid),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (t.completionPct / 100).clamp(0, 1),
                    minHeight: 10,
                    backgroundColor: AppTheme.border,
                    color: AppTheme.paid,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                    'Payment completion: ${t.completionPct.toStringAsFixed(1)}%',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DashStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _DashStat(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: color),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}


class _SeasonsTab extends ConsumerWidget {
  const _SeasonsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(periodsProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: periods.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text('No seasons yet. Click "Create Season" to add one.',
                  style: TextStyle(color: AppTheme.textMuted)),
            );
          }
          return SurfaceBox(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Start')),
                    DataColumn(label: Text('End')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Closed at')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: list.map((p) {
                    return DataRow(cells: [
                      DataCell(Text(p.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(Text(p.startDate)),
                      DataCell(Text(p.endDate)),
                      DataCell(_statusBadge(p)),
                      DataCell(Text(p.closedAt == null
                          ? '—'
                          : p.closedAt!.split('T').first)),
                      DataCell(Row(
                        children: [
                          if (p.isDraft)
                            IconButton(
                              tooltip: 'Open season',
                              icon: const Icon(Icons.play_arrow_outlined,
                                  color: AppTheme.paid),
                              onPressed: () => _openWizard(context, ref, p),
                            ),
                          if (p.isActive)
                            IconButton(
                              tooltip: 'Close season',
                              icon: const Icon(Icons.stop_circle_outlined,
                                  color: AppTheme.notPaid),
                              onPressed: () => _closeSeason(context, ref, p),
                            ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusBadge(AccommodationPeriod p) {
    Color color;
    if (p.isActive) {
      color = AppTheme.paid;
    } else if (p.isClosed) {
      color = AppTheme.textMuted;
    } else {
      color = AppTheme.partial;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(p.status,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w800, fontSize: 11.5)),
    );
  }

  Future<void> _openWizard(
      BuildContext context, WidgetRef ref, AccommodationPeriod p) async {
    final candidates = await ref.read(accommodatedFullTimeProvider.future);
    if (!context.mounted) return;
    if (candidates.isEmpty) {
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('No accommodated full-time students'),
          content: Text(
              'Allocate full-time students to rooms before opening a season.'),
        ),
      );
      return;
    }

    final selected = <int>{};
    final amountCtrl = TextEditingController(text: '1500');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Open ${p.name} — Confirm returning students'),
          content: SizedBox(
            width: 520,
            height: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Tick returning students. Each ticked student gets a fresh NOT PAID obligation.'),
                const SizedBox(height: 8),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Amount due per confirmed student'),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: candidates.map((s) {
                      final ticked = selected.contains(s.id);
                      return CheckboxListTile(
                        dense: true,
                        value: ticked,
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            selected.add(s.id);
                          } else {
                            selected.remove(s.id);
                          }
                        }),
                        title: Text('${s.studentId} — ${s.fullName}'),
                      );
                    }).toList(),
                  ),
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
                child: Text('Open with ${selected.length} confirmed')),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
      try {
        await ref.read(periodRepositoryProvider).openPeriod(
              periodId: p.id,
              confirmedStudentIds: selected.toList(),
              amountDue: amount,
            );
        ref.invalidate(periodsProvider);
        ref.invalidate(activePeriodProvider);
      } catch (e) {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Could not open season'),
              content: Text(e.toString().replaceFirst('Exception: ', '')),
            ),
          );
        }
      }
    }
  }

  Future<void> _closeSeason(
      BuildContext context, WidgetRef ref, AccommodationPeriod p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Close ${p.name}?'),
        content: const Text(
            'Closing this season prevents new payments. All historical payment records, statuses and outstanding balances remain intact.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.notPaid),
            child: const Text('Close Season'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(periodRepositoryProvider).closePeriod(p.id);
      ref.invalidate(periodsProvider);
      ref.invalidate(activePeriodProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Season "${p.name}" closed.')),
        );
      }
    }
  }
}

class _PaymentHistoryTab extends ConsumerStatefulWidget {
  const _PaymentHistoryTab();

  @override
  ConsumerState<_PaymentHistoryTab> createState() => _PaymentHistoryTabState();
}

class _PaymentHistoryTabState extends ConsumerState<_PaymentHistoryTab> {
  int? _selectedPeriodId;
  String _filter = 'ALL';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(periodsProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: periods.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text('Create a season first to see payment history.',
                  style: TextStyle(color: AppTheme.textMuted)),
            );
          }
          final selectedId = _selectedPeriodId ??
              (list.any((p) => p.isActive)
                  ? list.firstWhere((p) => p.isActive).id
                  : list.first.id);
          final selectedPeriod = list.firstWhere((p) => p.id == selectedId);
          final rows = ref.watch(seasonHistoryProvider(selectedId));
          final totals = ref.watch(seasonTotalsProvider(selectedId));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    child: DropdownButtonFormField<int>(
                      value: selectedId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Season'),
                      items: list
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.name}  (${p.status})'),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedPeriodId = v),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search student…',
                      ),
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                  ),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ALL', label: Text('All')),
                      ButtonSegment(value: 'PAID', label: Text('Paid')),
                      ButtonSegment(
                          value: 'PARTIALLY_PAID', label: Text('Partial')),
                      ButtonSegment(value: 'NOT_PAID', label: Text('Unpaid')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) =>
                        setState(() => _filter = s.first),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              totals.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error: $e'),
                data: (t) => Container(
                  padding: const EdgeInsets.all(16),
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
                      Expanded(
                          child: _TotTile(
                              'Season', selectedPeriod.name, AppTheme.blue)),
                      Expanded(
                          child: _TotTile(
                              'Expected',
                              '${t.expected} · ${t.totalDue.toStringAsFixed(2)}',
                              AppTheme.blue)),
                      Expanded(
                          child: _TotTile(
                              'Collected',
                              '${t.paid} · ${t.totalPaid.toStringAsFixed(2)}',
                              AppTheme.paid)),
                      Expanded(
                          child: _TotTile(
                              'Outstanding',
                              '${t.notPaid + t.partiallyPaid} · ${t.totalOutstanding.toStringAsFixed(2)}',
                              AppTheme.notPaid)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: rows.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (allRows) {
                    final filtered = allRows.where((r) {
                      if (_filter != 'ALL' && r.status != _filter) {
                        return false;
                      }
                      if (_query.isNotEmpty &&
                          !r.studentName.toLowerCase().contains(_query) &&
                          !r.studentCode.toLowerCase().contains(_query)) {
                        return false;
                      }
                      return true;
                    }).toList();
                    if (filtered.isEmpty) {
                      return const Center(
                          child: Text('No records match the filter.'));
                    }
                    return SurfaceBox(
                      padding: EdgeInsets.zero,
                      child: SingleChildScrollView(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columnSpacing: 20,
                            columns: const [
                              DataColumn(label: Text('Student')),
                              DataColumn(label: Text('Student ID')),
                              DataColumn(label: Text('House')),
                              DataColumn(label: Text('Room')),
                              DataColumn(label: Text('Due'), numeric: true),
                              DataColumn(label: Text('Paid'), numeric: true),
                              DataColumn(
                                  label: Text('Outstanding'), numeric: true),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Paid on')),
                              DataColumn(label: Text('Method')),
                            ],
                            rows: filtered.map((r) {
                              return DataRow(cells: [
                                DataCell(Text(r.studentName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600))),
                                DataCell(Text(r.studentCode)),
                                DataCell(Text(r.houseName ?? '—')),
                                DataCell(Text(r.roomNumber ?? '—')),
                                DataCell(Text(r.amountDue.toStringAsFixed(2))),
                                DataCell(
                                    Text(r.amountPaid.toStringAsFixed(2))),
                                DataCell(Text(
                                    r.outstanding.toStringAsFixed(2),
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: r.outstanding > 0
                                            ? AppTheme.notPaid
                                            : AppTheme.paid))),
                                DataCell(StatusBadge(r.status)),
                                DataCell(Text(r.paymentDate == null
                                    ? '—'
                                    : r.paymentDate!.split('T').first)),
                                DataCell(Text(r.paymentMethod ?? '—')),
                              ]);
                            }).toList(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TotTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _TotTile(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
