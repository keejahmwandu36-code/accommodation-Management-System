import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/daily_stay.dart';
import '../../state/daily_provider.dart';
import '../../state/house_provider.dart';
import '../../state/room_provider.dart';
import '../../state/student_provider.dart';

class DailyScreen extends ConsumerStatefulWidget {
  const DailyScreen({super.key});

  @override
  ConsumerState<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends ConsumerState<DailyScreen> {
  int? _studentId;
  int? _roomId;
  DateTime _arrival = DateTime.now();
  DateTime _departure = DateTime.now();
  final _rateCtrl = TextEditingController(text: '50');
  final _paidCtrl = TextEditingController(text: '0');
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _rateCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  int _billable() {
    final a = DateTime(_arrival.year, _arrival.month, _arrival.day);
    final d = DateTime(_departure.year, _departure.month, _departure.day);
    final diff = d.difference(a).inDays + 1;
    return diff < 1 ? 0 : diff;
  }

  double get _total {
    final rate = double.tryParse(_rateCtrl.text.trim()) ?? 0;
    return _billable() * rate;
  }

  Future<void> _pickDate({required bool arrival}) async {
    final d = await showDatePicker(
      context: context,
      initialDate: arrival ? _arrival : _departure,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) {
      setState(() {
        if (arrival) {
          _arrival = d;
          if (_departure.isBefore(_arrival)) _departure = _arrival;
        } else {
          _departure = d;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (_studentId == null || _roomId == null) {
      setState(() => _error = 'Select a student and a room.');
      return;
    }
    if (_billable() <= 0) {
      setState(() => _error = 'Departure must be on/after arrival.');
      return;
    }
    final rate = double.tryParse(_rateCtrl.text.trim());
    if (rate == null || rate < 0) {
      setState(() => _error = 'Enter a valid daily rate.');
      return;
    }
    final paid = double.tryParse(_paidCtrl.text.trim()) ?? 0;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(dailyRepositoryProvider).createStay(
            studentId: _studentId!,
            roomId: _roomId!,
            arrival: _arrival,
            departure: _departure,
            dailyRate: rate,
            amountPaid: paid,
          );
      setState(() {
        _studentId = null;
        _roomId = null;
        _paidCtrl.text = '0';
      });
      ref.invalidate(dailyStaysProvider);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(activeStudentsAllProvider);
    final allRooms = ref.watch(allRoomsProvider);
    final stays = ref.watch(dailyStaysProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Daily Accommodation',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Record a daily stay',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: students.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (list) => DropdownButtonFormField<int>(
                            value: _studentId,
                            decoration:
                                const InputDecoration(labelText: 'Student *'),
                            items: list
                                .map((s) => DropdownMenuItem(
                                      value: s.id,
                                      child: Text(
                                          '${s.studentId} — ${s.fullName}'),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _studentId = v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: allRooms.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (rooms) => DropdownButtonFormField<int>(
                            value: _roomId,
                            decoration:
                                const InputDecoration(labelText: 'Room *'),
                            items: rooms
                                .map((r) => DropdownMenuItem(
                                      value: r.room.id,
                                      child: Text(
                                          '${r.room.roomNumber} (${r.occupied}/${r.room.maxOccupants})'),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _roomId = v),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(arrival: true),
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                              'Arrival: ${_arrival.toIso8601String().split('T').first}'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(arrival: false),
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                              'Departure: ${_departure.toIso8601String().split('T').first}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _rateCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Daily rate *'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _paidCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Amount paid'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Billable days: ${_billable()}'),
                              Text(
                                  'Total: ${_total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _busy ? null : _submit,
                        icon: const Icon(Icons.save),
                        label: const Text('Save Stay'),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Recorded Stays',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            child: stays.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) => list.isEmpty
                  ? const Center(child: Text('No daily stays recorded yet.'))
                  : Card(
                      child: SingleChildScrollView(
                        child: SizedBox(
                          width: double.infinity,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Student')),
                              DataColumn(label: Text('House')),
                              DataColumn(label: Text('Room')),
                              DataColumn(label: Text('Arrival')),
                              DataColumn(label: Text('Departure')),
                              DataColumn(label: Text('Days'), numeric: true),
                              DataColumn(label: Text('Rate'), numeric: true),
                              DataColumn(label: Text('Total'), numeric: true),
                              DataColumn(label: Text('Paid'), numeric: true),
                              DataColumn(label: Text('Status')),
                            ],
                            rows: list.map((v) {
                              return DataRow(cells: [
                                DataCell(Text(
                                    '${v.studentName} (${v.studentCode})')),
                                DataCell(Text(v.houseName)),
                                DataCell(Text(v.roomNumber)),
                                DataCell(Text(v.stay.arrivalDate)),
                                DataCell(Text(v.stay.departureDate)),
                                DataCell(Text('${v.stay.billableDays}')),
                                DataCell(
                                    Text(v.stay.dailyRate.toStringAsFixed(2))),
                                DataCell(
                                    Text(v.stay.totalAmount.toStringAsFixed(2))),
                                DataCell(
                                    Text(v.stay.amountPaid.toStringAsFixed(2))),
                                DataCell(_statusChip(v.status)),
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

  Widget _statusChip(String status) {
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
}
