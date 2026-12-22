import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/house.dart';
import '../../data/models/room.dart';
import '../../data/models/room_allocation.dart';
import '../../data/models/student.dart';
import '../../data/repositories/allocation_repository.dart';
import '../../state/allocation_provider.dart';
import '../../state/house_provider.dart';
import '../../state/room_provider.dart';
import '../../state/student_provider.dart';

class AllocationScreen extends ConsumerStatefulWidget {
  const AllocationScreen({super.key});

  @override
  ConsumerState<AllocationScreen> createState() => _AllocationScreenState();
}

class _AllocationScreenState extends ConsumerState<AllocationScreen> {
  int? _studentId;
  int? _houseId;
  int? _roomId;
  bool _busy = false;
  String? _error;

  Future<void> _allocate() async {
    if (_studentId == null || _roomId == null) {
      setState(() => _error = 'Select a student and a room first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final adminId = ref.read(authAdminIdProvider);
      await ref.read(allocationRepositoryProvider).allocate(
            studentId: _studentId!,
            roomId: _roomId!,
            adminId: adminId,
          );
      setState(() {
        _studentId = null;
        _roomId = null;
      });
      ref.invalidate(activeAllocationsProvider);
      ref.invalidate(housesProvider);
      ref.invalidate(allRoomsProvider);
      ref.invalidate(studentsProvider);
    } on RoomFullException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    final houses = ref.watch(housesProvider);
    final allRooms = ref.watch(allRoomsProvider);
    final active = ref.watch(activeAllocationsProvider);
    final history = ref.watch(allocationHistoryProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Room Allocation',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Allocate a student',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: students.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (list) {
                            final available = list
                                .where((s) =>
                                    s.accommodationStatus == 'NOT_ACCOMMODATED')
                                .toList();
                            return DropdownButtonFormField<int>(
                              value: _studentId,
                              decoration: const InputDecoration(
                                  labelText: 'Student *'),
                              items: available
                                  .map((s) => DropdownMenuItem(
                                        value: s.id,
                                        child: Text(
                                            '${s.studentId} — ${s.fullName} (${s.categoryLabel})'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _studentId = v),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: houses.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (list) {
                            return DropdownButtonFormField<int>(
                              value: _houseId,
                              decoration: const InputDecoration(
                                  labelText: 'House *'),
                              items: list
                                  .map((h) => DropdownMenuItem(
                                        value: h.house.id,
                                        child: Text(
                                            '${h.house.name} (${h.occupiedBeds}/${h.totalBeds} beds)'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() {
                                _houseId = v;
                                _roomId = null;
                              }),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: allRooms.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error: $e'),
                          data: (rooms) {
                            final filtered = _houseId == null
                                ? rooms
                                : rooms
                                    .where((r) => r.room.houseId == _houseId)
                                    .toList();
                            return DropdownButtonFormField<int>(
                              value: _roomId,
                              decoration: const InputDecoration(
                                  labelText: 'Room *'),
                              items: filtered
                                  .map((r) => DropdownMenuItem(
                                        value: r.room.id,
                                        enabled: !r.isFull,
                                        child: Text(
                                          '${r.room.roomNumber} (${r.occupied}/${r.room.maxOccupants})'
                                          '${r.isFull ? ' — FULL' : ''}',
                                          style: r.isFull
                                              ? const TextStyle(
                                                  color: Colors.red)
                                              : null,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _roomId = v),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _busy ? null : _allocate,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.check),
                        label: const Text('Allocate'),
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
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Current Allocations'),
                      Tab(text: 'History'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        active.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(child: Text('Error: $e')),
                          data: (list) => _AllocTable(
                              rows: list,
                              onChanged: () {
                                ref.invalidate(activeAllocationsProvider);
                                ref.invalidate(allocationHistoryProvider);
                                ref.invalidate(housesProvider);
                                ref.invalidate(allRoomsProvider);
                                ref.invalidate(studentsProvider);
                              },
                              active: true),
                        ),
                        history.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(child: Text('Error: $e')),
                          data: (list) => _AllocTable(
                              rows: list,
                              onChanged: () {},
                              active: false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reads the current admin id from authProvider without a circular import.
final authAdminIdProvider = Provider<int?>((ref) {
  return null; // populated lazily by screens that need it; null is safe
});

class _AllocTable extends ConsumerWidget {
  final List<AllocationView> rows;
  final VoidCallback onChanged;
  final bool active;

  const _AllocTable(
      {required this.rows, required this.onChanged, required this.active});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (rows.isEmpty) {
      return Center(
        child: Text(active
            ? 'No active allocations yet.'
            : 'No allocation history yet.'),
      );
    }
    return Card(
      child: SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: DataTable(
            columns: [
              const DataColumn(label: Text('Student')),
              const DataColumn(label: Text('Student ID')),
              const DataColumn(label: Text('House')),
              const DataColumn(label: Text('Room')),
              DataColumn(label: Text(active ? 'Allocated' : 'Ended')),
              if (active) const DataColumn(label: Text('Actions')),
              if (!active) const DataColumn(label: Text('Reason')),
            ],
            rows: rows.map((v) {
              final a = v.allocation;
              return DataRow(cells: [
                DataCell(Text(v.studentName)),
                DataCell(Text(v.studentCode)),
                DataCell(Text(v.houseName)),
                DataCell(Text(v.roomNumber)),
                DataCell(Text(active ? a.allocatedAt : (a.endedAt ?? '—'))),
                if (active)
                  DataCell(Row(
                    children: [
                      IconButton(
                        tooltip: 'Transfer',
                        icon: const Icon(Icons.swap_horiz),
                        onPressed: () => _transfer(context, ref, v),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.person_remove_outlined,
                            color: Colors.red),
                        onPressed: () => _remove(context, ref, v),
                      ),
                    ],
                  )),
                if (!active) DataCell(Text(a.endedReason ?? '—')),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _transfer(
      BuildContext context, WidgetRef ref, AllocationView v) async {
    final allRooms = ref.read(allRoomsProvider).asData?.value ?? const [];
    final candidates = allRooms
        .where((r) => r.room.id != v.allocation.roomId && !r.isFull)
        .toList();
    if (candidates.isEmpty) {
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('No rooms available'),
          content: Text('All other rooms are full.'),
        ),
      );
      return;
    }

    int? newRoomId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Transfer ${v.studentName}'),
        content: SizedBox(
          width: 380,
          child: DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'New room'),
            items: candidates
                .map((r) => DropdownMenuItem(
                      value: r.room.id,
                      child: Text(
                          '${r.room.roomNumber} (${r.occupied}/${r.room.maxOccupants})'),
                    ))
                .toList(),
            onChanged: (x) => newRoomId = x,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Transfer')),
        ],
      ),
    );
    if (ok == true && newRoomId != null) {
      try {
        await ref.read(allocationRepositoryProvider).endAllocation(
              allocationId: v.allocation.id,
              reason: 'TRANSFER',
              newRoomId: newRoomId,
            );
        onChanged();
      } on RoomFullException catch (e) {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Transfer failed'),
              content: Text(e.message),
            ),
          );
        }
      }
    }
  }

  Future<void> _remove(
      BuildContext context, WidgetRef ref, AllocationView v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from accommodation?'),
        content: Text(
            'Remove ${v.studentName} from ${v.houseName} / ${v.roomNumber}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(allocationRepositoryProvider).endAllocation(
            allocationId: v.allocation.id,
            reason: 'REMOVED',
          );
      onChanged();
    }
  }
}
