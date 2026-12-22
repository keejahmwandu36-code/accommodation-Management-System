import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/room.dart';
import '../../state/house_provider.dart';
import '../../state/room_provider.dart';
import 'room_form_dialog.dart';

class RoomsScreen extends ConsumerWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final houses = ref.watch(housesProvider);
    final selectedId = ref.watch(selectedHouseIdProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Rooms',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(width: 16),
              Expanded(
                child: houses.when(
                  loading: () => const Text('Loading houses…'),
                  error: (e, _) => Text('Error: $e'),
                  data: (list) {
                    if (list.isEmpty) {
                      return const Text('No houses yet — add a house first.',
                          style: TextStyle(color: Colors.black54));
                    }
                    final validId = list.any((h) => h.house.id == selectedId)
                        ? selectedId
                        : list.first.house.id;
                    return DropdownButton<int>(
                      value: validId,
                      isExpanded: true,
                      items: list
                          .map((h) => DropdownMenuItem(
                                value: h.house.id,
                                child: Text(
                                    '${h.house.name}  (${h.roomCount} rooms · ${h.occupiedBeds}/${h.totalBeds} beds)'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          ref.read(selectedHouseIdProvider.notifier).state = v;
                        }
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              houses.when(
                data: (list) {
                  final id = list.any((h) => h.house.id == selectedId)
                      ? selectedId
                      : (list.isNotEmpty ? list.first.house.id : null);
                  if (id == null) return const SizedBox.shrink();
                  return FilledButton.icon(
                    onPressed: () async {
                      await showDialog(
                        context: context,
                        builder: (_) => RoomFormDialog(houseId: id),
                      );
                      ref.invalidate(roomsByHouseProvider(id));
                      ref.invalidate(housesProvider);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Room'),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: houses.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return const Center(
                    child: Text('Create a house first, then add rooms to it.'),
                  );
                }
                final id = list.any((h) => h.house.id == selectedId)
                    ? selectedId
                    : list.first.house.id;
                final rooms = ref.watch(roomsByHouseProvider(id!));
                return rooms.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (rows) => _RoomTable(houseId: id, rows: rows),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomTable extends ConsumerWidget {
  final int houseId;
  final List<RoomWithOccupancy> rows;
  const _RoomTable({required this.houseId, required this.rows});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (rows.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.meeting_room_outlined,
                size: 64, color: Colors.black26),
            SizedBox(height: 8),
            Text('No rooms in this house yet.'),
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
              DataColumn(label: Text('Room')),
              DataColumn(label: Text('Max'), numeric: true),
              DataColumn(label: Text('Occupied'), numeric: true),
              DataColumn(label: Text('Available'), numeric: true),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: rows.map((r) {
              final full = r.isFull;
              return DataRow(cells: [
                DataCell(Text(r.room.roomNumber,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text('${r.room.maxOccupants}')),
                DataCell(Text('${r.occupied}')),
                DataCell(Text('${r.available}')),
                DataCell(Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: full
                        ? Colors.red.withOpacity(0.15)
                        : Colors.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    r.statusLabel,
                    style: TextStyle(
                      color:
                          full ? Colors.red.shade700 : Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                )),
                DataCell(Row(
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) =>
                              RoomFormDialog(houseId: houseId, room: r.room),
                        );
                        ref.invalidate(roomsByHouseProvider(houseId));
                        ref.invalidate(housesProvider);
                      },
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon:
                          const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _confirmDelete(context, ref, r),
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
      BuildContext context, WidgetRef ref, RoomWithOccupancy r) async {
    final repo = ref.read(roomRepositoryProvider);
    final active = await repo.activeAllocations(r.room.id);
    if (!context.mounted) return;
    if (active > 0) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cannot delete room'),
          content: Text(
              'Room "${r.room.roomNumber}" has $active active occupant(s). Remove them first.'),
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
        title: const Text('Delete room?'),
        content: Text(
            'Delete "${r.room.roomNumber}" from this house? This cannot be undone.'),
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
      await repo.delete(r.room.id);
      ref.invalidate(roomsByHouseProvider(houseId));
      ref.invalidate(housesProvider);
    }
  }
}
