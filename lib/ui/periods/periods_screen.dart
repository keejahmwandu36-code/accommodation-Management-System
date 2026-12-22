import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/accommodation_period.dart';
import '../../state/period_provider.dart';

class PeriodsScreen extends ConsumerWidget {
  const PeriodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(periodsProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Three-Month Accommodation Periods',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _createDialog(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Create Period'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: periods.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) => list.isEmpty
                  ? const Center(
                      child: Text(
                          'No periods yet. Create one (e.g. "January – March 2026").'))
                  : Card(
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: double.infinity,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Name')),
                              DataColumn(label: Text('Start')),
                              DataColumn(label: Text('End')),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: list.map((p) {
                              return DataRow(cells: [
                                DataCell(Text(p.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600))),
                                DataCell(Text(p.startDate)),
                                DataCell(Text(p.endDate)),
                                DataCell(_statusChip(p)),
                                DataCell(Row(
                                  children: [
                                    if (p.isDraft)
                                      IconButton(
                                        tooltip: 'Open period',
                                        icon: const Icon(
                                            Icons.play_arrow_outlined,
                                            color: Colors.green),
                                        onPressed: () =>
                                            _openDialog(context, ref, p),
                                      ),
                                    if (p.isActive)
                                      IconButton(
                                        tooltip: 'Close period',
                                        icon: const Icon(
                                            Icons.stop_circle_outlined,
                                            color: Colors.red),
                                        onPressed: () =>
                                            _closePeriod(context, ref, p),
                                      ),
                                  ],
                                )),
                              ]);
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(AccommodationPeriod p) {
    MaterialColor color;
    switch (p.status) {
      case 'ACTIVE':
        color = Colors.green;
        break;
      case 'CLOSED':
        color = Colors.grey;
        break;
      default:
        color = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(p.status,
          style: TextStyle(
              color: color.shade700, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  Future<void> _createDialog(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final start = TextEditingController(
        text: DateTime.now().toIso8601String().split('T').first);
    final end = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Period'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(
                    labelText: 'Period name (e.g. January – March 2026) *'),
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
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create')),
        ],
      ),
    );

    if (ok == true &&
        name.text.trim().isNotEmpty &&
        start.text.trim().isNotEmpty &&
        end.text.trim().isNotEmpty) {
      await ref
          .read(periodRepositoryProvider)
          .create(name.text, start.text.trim(), end.text.trim());
      ref.invalidate(periodsProvider);
    }
  }

  Future<void> _openDialog(
      BuildContext context, WidgetRef ref, AccommodationPeriod p) async {
    final candidates = await ref.read(accommodatedFullTimeProvider.future);
    if (!context.mounted) return;

    if (candidates.isEmpty) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('No accommodated full-time students'),
          content: const Text(
              'Allocate full-time students to rooms before opening a period.'),
        ),
      );
      return;
    }

    final selected = <int>{};
    final amountCtrl = TextEditingController(text: '0');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: Text('Open ${p.name} — Confirm returning students'),
            content: SizedBox(
              width: 520,
              height: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Tick students returning for this period. Only ticked students receive a NOT PAID payment record.'),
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
                          value: ticked,
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                selected.add(s.id);
                              } else {
                                selected.remove(s.id);
                              }
                            });
                          },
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
          );
        },
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
      await ref.read(periodRepositoryProvider).openPeriod(
            periodId: p.id,
            confirmedStudentIds: selected.toList(),
            amountDue: amount,
          );
      ref.invalidate(periodsProvider);
    }
  }

  Future<void> _closePeriod(
      BuildContext context, WidgetRef ref, AccommodationPeriod p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Close period?'),
        content: Text(
            'Closing "${p.name}" keeps all payment history and prevents new payments being added to it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Close period')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(periodRepositoryProvider).closePeriod(p.id);
      ref.invalidate(periodsProvider);
    }
  }
}
