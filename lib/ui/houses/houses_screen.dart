import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/house.dart';
import '../../state/house_provider.dart';
import 'house_form_dialog.dart';

class HousesScreen extends ConsumerWidget {
  const HousesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final houses = ref.watch(housesProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Houses',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Add House'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: houses.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                  child: Text('Error: $e', style: const TextStyle(color: Colors.red))),
              data: (list) => _HouseTable(list: list),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref,
      {House? house}) async {
    await showDialog(
      context: context,
      builder: (_) => HouseFormDialog(house: house),
    );
    ref.invalidate(housesProvider);
  }
}

class _HouseTable extends ConsumerWidget {
  final List<HouseStats> list;
  const _HouseTable({required this.list});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (list.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_work_outlined, size: 64, color: Colors.black26),
            SizedBox(height: 8),
            Text('No houses yet. Click "Add House" to create one.'),
          ],
        ),
      );
    }
    return Card(
      child: SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('House')),
              DataColumn(label: Text('Code')),
              DataColumn(label: Text('Rooms'), numeric: true),
              DataColumn(label: Text('Total Beds'), numeric: true),
              DataColumn(label: Text('Occupied'), numeric: true),
              DataColumn(label: Text('Available'), numeric: true),
              DataColumn(label: Text('Actions')),
            ],
            rows: list.map((s) {
              final h = s.house;
              return DataRow(cells: [
                DataCell(Text(h.name,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(h.code ?? '—')),
                DataCell(Text('${s.roomCount}')),
                DataCell(Text('${s.totalBeds}')),
                DataCell(Text('${s.occupiedBeds}')),
                DataCell(Text('${s.availableBeds}')),
                DataCell(Row(
                  children: [
                    IconButton(
                      tooltip: 'Open rooms',
                      icon: const Icon(Icons.meeting_room_outlined),
                      onPressed: () {
                        ref.read(selectedHouseIdProvider.notifier).state = h.id;
                        // Switch shell section to Rooms
                        ref.read(openRoomsForHouseProvider.notifier).state = h.id;
                      },
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) => HouseFormDialog(house: h),
                        );
                        ref.invalidate(housesProvider);
                      },
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _confirmDelete(context, ref, s),
                    ),
                  ],
                )),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, HouseStats s) async {
    final repo = ref.read(houseRepositoryProvider);
    final rooms = await repo.roomsInHouse(s.house.id);
    final active = await repo.activeAllocationsInHouse(s.house.id);

    if (!context.mounted) return;
    if (rooms > 0) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cannot delete house'),
          content: Text(
              '"${s.house.name}" has $rooms room(s). Delete the rooms first.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK')),
          ],
        ),
      );
      return;
    }
    if (active > 0) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cannot delete house'),
          content: Text(
              '"${s.house.name}" still has $active active allocation(s). Remove allocations first.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK')),
          ],
        ),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete house?'),
        content: Text('Delete "${s.house.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.delete(s.house.id);
      ref.invalidate(housesProvider);
    }
  }
}

