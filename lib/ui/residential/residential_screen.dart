import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/residential.dart';
import '../../state/residential_provider.dart';
import '../../state/student_provider.dart';
import '../../state/payment_provider.dart';

class ResidentialScreen extends ConsumerWidget {
  const ResidentialScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(residentialPeriodsProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Residential Management',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _createPeriod(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Create Residential Period'),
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
                      child: Text('No residential periods yet.'))
                  : ListView(
                      children: list
                          .map((p) => _PeriodCard(period: p))
                          .toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createPeriod(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final start = TextEditingController(
        text: DateTime.now().toIso8601String().split('T').first);
    final end = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Residential Period'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(
                    labelText: 'Name (e.g. "Residential Month 2026") *'),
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
          .read(residentialRepositoryProvider)
          .createPeriod(name.text, start.text.trim(), end.text.trim());
      ref.invalidate(residentialPeriodsProvider);
    }
  }
}

class _PeriodCard extends ConsumerWidget {
  final ResidentialPeriod period;
  const _PeriodCard({required this.period});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participants = ref.watch(residentialParticipantsProvider(period.id));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(period.name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('${period.startDate} → ${period.endDate}',
                          style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
                _statusChip(period),
                const SizedBox(width: 8),
                if (period.isDraft)
                  FilledButton.icon(
                    onPressed: () async {
                      await ref
                          .read(residentialRepositoryProvider)
                          .setPeriodStatus(period.id, 'ACTIVE');
                      ref.invalidate(residentialPeriodsProvider);
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Activate'),
                  ),
                if (period.isActive)
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref
                          .read(residentialRepositoryProvider)
                          .setPeriodStatus(period.id, 'CLOSED');
                      ref.invalidate(residentialPeriodsProvider);
                    },
                    icon: const Icon(Icons.stop),
                    label: const Text('Close'),
                  ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _addParticipant(context, ref),
                  icon: const Icon(Icons.person_add),
                  label: const Text('Add Participant'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            participants.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (rows) => rows.isEmpty
                  ? const Text('No participants yet.',
                      style: TextStyle(color: Colors.black54))
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Student')),
                          DataColumn(label: Text('ID')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Fee Due'), numeric: true),
                          DataColumn(label: Text('Paid'), numeric: true),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: rows.map((p) {
                          return DataRow(cells: [
                            DataCell(Text(p.studentName)),
                            DataCell(Text(p.studentCode)),
                            DataCell(Text(p.category == 'FULL_TIME'
                                ? 'Full-time'
                                : 'Distance')),
                            DataCell(Text(p.feeDue.toStringAsFixed(2))),
                            DataCell(Text(p.amountPaid.toStringAsFixed(2))),
                            DataCell(_paymentChip(p.statusLabel)),
                            DataCell(Row(
                              children: [
                                if (p.paymentId != null)
                                  IconButton(
                                    tooltip: 'Record payment',
                                    icon: const Icon(Icons.payments_outlined),
                                    onPressed: () =>
                                        _recordPayment(context, ref, p),
                                  ),
                                IconButton(
                                  tooltip: 'Remove',
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                  onPressed: () async {
                                    await ref
                                        .read(residentialRepositoryProvider)
                                        .removeParticipant(p.participantId);
                                    ref.invalidate(
                                        residentialParticipantsProvider(
                                            period.id));
                                  },
                                ),
                              ],
                            )),
                          ]);
                        }).toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(ResidentialPeriod p) {
    final color = p.isActive
        ? Colors.green
        : p.isClosed
            ? Colors.grey
            : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(p.status,
          style: TextStyle(
              color: color == Colors.green
                  ? Colors.green.shade700
                  : color == Colors.grey
                      ? Colors.grey.shade700
                      : Colors.orange.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 12)),
    );
  }

  Widget _paymentChip(String status) {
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

  Future<void> _addParticipant(BuildContext context, WidgetRef ref) async {
    final students = await ref.read(activeStudentsAllProvider.future);
    if (!context.mounted) return;

    int? studentId;
    final feeCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add participant — ${period.name}'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Distance students are always eligible. Full-time students can be added only if they are remaining at school during the residential month.'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Student *'),
                items: students
                    .map((s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                              '${s.studentId} — ${s.fullName} (${s.categoryLabel})'),
                        ))
                    .toList(),
                onChanged: (v) => studentId = v,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Fee due *'),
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
              child: const Text('Add')),
        ],
      ),
    );

    if (ok == true && studentId != null) {
      final fee = double.tryParse(feeCtrl.text.trim()) ?? 0;
      await ref.read(residentialRepositoryProvider).addParticipant(
            periodId: period.id,
            studentId: studentId!,
            feeDue: fee,
          );
      ref.invalidate(residentialParticipantsProvider(period.id));
    }
  }

  Future<void> _recordPayment(
      BuildContext context, WidgetRef ref, ResidentialParticipantView p) async {
    final amountCtrl =
        TextEditingController(text: p.amountPaid.toStringAsFixed(2));
    final methodCtrl = TextEditingController(text: 'CASH');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record payment — ${p.studentName}'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Fee due: ${p.feeDue.toStringAsFixed(2)}'),
              const SizedBox(height: 8),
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

    if (ok == true && p.paymentId != null) {
      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
      await ref.read(paymentRepositoryProvider).recordPayment(
            paymentId: p.paymentId!,
            amountPaid: amount,
            method: methodCtrl.text.trim(),
          );
      ref.invalidate(residentialParticipantsProvider(period.id));
    }
  }
}
