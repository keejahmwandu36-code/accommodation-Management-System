import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/report_repository.dart';
import '../../services/report_service.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _selected = 'student_list';
  ReportTable? _report;
  bool _busy = false;

  final _repo = ReportRepository();
  final _service = ReportService();

  static const _options = {
    'student_list': 'Student Accommodation List',
    'house_occ': 'House Occupancy Report',
    'room_occ': 'Room Occupancy Report',
    'unpaid': 'Unpaid Students Report',
    'three_month': 'Three-Month Payment Report',
    'residential': 'Residential Payment Report',
    'daily': 'Daily Accommodation Report',
    'outstanding': 'Outstanding Balance Report',
  };

  Future<void> _generate() async {
    setState(() {
      _busy = true;
      _report = null;
    });
    try {
      ReportTable t;
      switch (_selected) {
        case 'student_list':
          t = await _repo.studentAccommodationList();
          break;
        case 'house_occ':
          t = await _repo.houseOccupancy();
          break;
        case 'room_occ':
          t = await _repo.roomOccupancy();
          break;
        case 'unpaid':
          t = await _repo.unpaidStudents();
          break;
        case 'three_month':
          t = await _repo.paymentsByCategory('THREE_MONTH_FIXED');
          break;
        case 'residential':
          t = await _repo.paymentsByCategory('RESIDENTIAL_MONTHLY');
          break;
        case 'daily':
          t = await _repo.paymentsByCategory('DAILY_ACCOMMODATION');
          break;
        case 'outstanding':
          t = await _repo.outstandingBalances();
          break;
        default:
          t = await _repo.studentAccommodationList();
      }
      setState(() => _report = t);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Report error: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export(String kind) async {
    if (_report == null) return;
    try {
      String? path;
      if (kind == 'pdf') {
        path = await _service.exportPdf(_report!);
      } else {
        path = await _service.exportExcel(_report!);
      }
      if (mounted && path != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Exported to $path')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Reports',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selected,
                  decoration: const InputDecoration(labelText: 'Report type'),
                  items: _options.entries
                      .map((e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selected = v!),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _generate,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Generate'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _report == null ? null : () => _export('pdf'),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Export PDF'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _report == null ? null : () => _export('excel'),
                icon: const Icon(Icons.table_chart),
                label: const Text('Export Excel'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (_report != null) ...[
            Text(_report!.title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Expanded(
              child: Card(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: _report!.headers
                          .map((h) => DataColumn(label: Text(h)))
                          .toList(),
                      rows: _report!.rows
                          .map((r) => DataRow(
                                cells: r
                                    .map((c) => DataCell(Text(c)))
                                    .toList(),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ),
            ),
          ] else
            const Expanded(
              child: Center(
                child: Text(
                    'Select a report type and click "Generate".'),
              ),
            ),
        ],
      ),
    );
  }
}
