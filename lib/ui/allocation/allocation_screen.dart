import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/house.dart';
import '../../data/models/room.dart';
import '../../data/models/room_allocation.dart';
import '../../data/models/student.dart';
import '../../data/repositories/allocation_repository.dart';
import '../../state/allocation_provider.dart';
import '../../state/house_provider.dart';
import '../../state/room_provider.dart';
import '../../state/student_provider.dart';
import '../widgets/ui_kit.dart';

class AllocationScreen extends ConsumerStatefulWidget {
  const AllocationScreen({super.key});

  @override
  ConsumerState<AllocationScreen> createState() => _AllocationScreenState();
}

class _AllocationScreenState extends ConsumerState<AllocationScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  Student? _selectedStudent;
  int? _houseId;
  int? _roomId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      ref.read(studentSearchQueryProvider.notifier).state = v;
    });
  }

  void _selectStudent(Student s) {
    setState(() {
      _selectedStudent = s;
      _houseId = null;
      _roomId = null;
      _error = null;
    });
  }

  void _clearStudent() {
    setState(() {
      _selectedStudent = null;
      _houseId = null;
      _roomId = null;
      _error = null;
    });
  }

  Future<void> _allocate() async {
    if (_selectedStudent == null || _roomId == null) {
      setState(() => _error = 'Select a student and a room first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(allocationRepositoryProvider).allocate(
            studentId: _selectedStudent!.id,
            roomId: _roomId!,
          );
      setState(() {
        _selectedStudent = null;
        _houseId = null;
        _roomId = null;
        _searchCtrl.clear();
      });
      ref.read(studentSearchQueryProvider.notifier).state = '';
      ref.invalidate(activeAllocationsProvider);
      ref.invalidate(housesProvider);
      ref.invalidate(allRoomsProvider);
      ref.invalidate(activeStudentsAllProvider);
    } on GenderMismatchException catch (e) {
      setState(() => _error = e.message);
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
    final active = ref.watch(activeAllocationsProvider);
    final history = ref.watch(allocationHistoryProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'Room Allocation',
            subtitle: 'Search for a student, then allocate them to a matching-gender room',
          ),
          const SizedBox(height: 20),

          // --- Allocate panel ---
          SurfaceBox(
            child: _AllocationPanel(
              searchController: _searchCtrl,
              onSearchChanged: _onSearchChanged,
              selectedStudent: _selectedStudent,
              onSelectStudent: _selectStudent,
              onClearStudent: _clearStudent,
              houseId: _houseId,
              onHouseChanged: (v) => setState(() {
                _houseId = v;
                _roomId = null;
              }),
              roomId: _roomId,
              onRoomChanged: (v) => setState(() => _roomId = v),
              error: _error,
              busy: _busy,
              onAllocate: _allocate,
            ),
          ),

          const SizedBox(height: 16),

          // --- Allocations list with tabs ---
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
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(child: Text('Error: $e')),
                          data: (list) => _AllocTable(
                            rows: list,
                            onChanged: () {
                              ref.invalidate(activeAllocationsProvider);
                              ref.invalidate(allocationHistoryProvider);
                              ref.invalidate(housesProvider);
                              ref.invalidate(allRoomsProvider);
                              ref.invalidate(activeStudentsAllProvider);
                            },
                            active: true,
                          ),
                        ),
                        history.when(
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(child: Text('Error: $e')),
                          data: (list) => _AllocTable(
                              rows: list, onChanged: () {}, active: false),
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

/// -------------------------------------------------------------
/// Allocation panel — responsive, search-driven
/// -------------------------------------------------------------
class _AllocationPanel extends ConsumerWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final Student? selectedStudent;
  final ValueChanged<Student> onSelectStudent;
  final VoidCallback onClearStudent;
  final int? houseId;
  final ValueChanged<int?> onHouseChanged;
  final int? roomId;
  final ValueChanged<int?> onRoomChanged;
  final String? error;
  final bool busy;
  final VoidCallback onAllocate;

  const _AllocationPanel({
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedStudent,
    required this.onSelectStudent,
    required this.onClearStudent,
    required this.houseId,
    required this.onHouseChanged,
    required this.roomId,
    required this.onRoomChanged,
    required this.error,
    required this.busy,
    required this.onAllocate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1. Find a student',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 10),
        _StudentSearchField(
          controller: searchController,
          onChanged: onSearchChanged,
          selected: selectedStudent,
          onClear: onClearStudent,
        ),
        if (selectedStudent == null) _SearchResults(onSelect: onSelectStudent),

        if (selectedStudent != null) ...[
          Builder(builder: (_) {
            final Student s = selectedStudent!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _SelectedStudentCard(student: s, onClear: onClearStudent),
                const SizedBox(height: 16),
                const Text('2. Choose house and room',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 10),
                _HouseAndRoomPicker(
                  student: s,
                  houseId: houseId,
                  roomId: roomId,
                  onHouseChanged: onHouseChanged,
                  onRoomChanged: onRoomChanged,
                ),
                const SizedBox(height: 16),
              ],
            );
          }),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: error == null
                    ? const SizedBox.shrink()
                    : _ErrorBanner(message: error!),
              ),
              if (error == null) const Spacer(),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: (busy || roomId == null) ? null : onAllocate,
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check),
                label: Text(busy ? 'Allocating…' : 'Allocate'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// -------------------------------------------------------------
/// Search field
/// -------------------------------------------------------------
class _StudentSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final Student? selected;
  final VoidCallback onClear;

  const _StudentSearchField({
    required this.controller,
    required this.onChanged,
    required this.selected,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: 'Search by name, surname or student ID…',
        suffixIcon: selected != null
            ? IconButton(
                tooltip: 'Clear selected student',
                icon: const Icon(Icons.close),
                onPressed: onClear,
              )
            : null,
      ),
      onChanged: onChanged,
    );
  }
}

/// -------------------------------------------------------------
/// Search results (inline list, max 20)
/// -------------------------------------------------------------
class _SearchResults extends ConsumerWidget {
  final ValueChanged<Student> onSelect;
  const _SearchResults({required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(studentSearchQueryProvider);
    if (query.trim().isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Type a name or student ID above to search.',
          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
      );
    }
    final results = ref.watch(studentSearchResultsProvider);
    return results.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Error: $e', style: const TextStyle(color: AppTheme.notPaid)),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.partialBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.partial, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No students match your search.',
                      style: TextStyle(
                          color: AppTheme.partial,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Container(
          margin: const EdgeInsets.only(top: 8),
          constraints: const BoxConstraints(maxHeight: 220),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF16243A)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF22324A)
                  : AppTheme.border,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(list.length, (i) {
                final s = list[i];
                final allocated = s.accommodationStatus == 'ACCOMMODATED';
                return Column(
                  children: [
                    InkWell(
                      onTap: () => onSelect(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(s.studentId,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted)),
                            const SizedBox(width: 12),
                            _GenderPill(gender: s.gender),
                            const SizedBox(width: 12),
                            _AllocStatusPill(allocated: allocated),
                          ],
                        ),
                      ),
                    ),
                    if (i < list.length - 1) const Divider(height: 1),
                  ],
                );
              }),
            ),
          ),
        );
      },
    );
  }
}

class _GenderPill extends StatelessWidget {
  final String? gender;
  const _GenderPill({this.gender});

  @override
  Widget build(BuildContext context) {
    final isMale = gender == 'MALE';
    final color = isMale ? AppTheme.blue : const Color(0xFFDB2777);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isMale ? Icons.male : Icons.female, size: 12, color: color),
          const SizedBox(width: 3),
          Text(isMale ? 'Male' : 'Female',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _AllocStatusPill extends StatelessWidget {
  final bool allocated;
  const _AllocStatusPill({required this.allocated});

  @override
  Widget build(BuildContext context) {
    final color = allocated ? AppTheme.notPaid : AppTheme.paid;
    final bg = allocated ? AppTheme.notPaidBg : AppTheme.paidBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        allocated ? 'Allocated' : 'Not allocated',
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Selected student details
/// -------------------------------------------------------------
class _SelectedStudentCard extends ConsumerWidget {
  final Student student;
  final VoidCallback onClear;
  const _SelectedStudentCard({required this.student, required this.onClear});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeAllocationsProvider).asData?.value ?? const [];
    String? currentHouse;
    String? currentRoom;
    for (final a in active) {
      if (a.allocation.studentId == student.id) {
        currentHouse = a.houseName;
        currentRoom = a.roomNumber;
      }
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.blueSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.blue,
            child: Text(
              student.fullName.isNotEmpty
                  ? student.fullName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.fullName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text('${student.studentId} · ${student.genderLabel}',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textMuted)),
                if (currentHouse != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.notPaidBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Already allocated: $currentHouse / $currentRoom',
                          style: const TextStyle(
                              color: AppTheme.notPaid,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Choose different student',
            icon: const Icon(Icons.close),
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// House + room pickers — responsive
/// -------------------------------------------------------------
class _HouseAndRoomPicker extends ConsumerWidget {
  final Student student;
  final int? houseId;
  final int? roomId;
  final ValueChanged<int?> onHouseChanged;
  final ValueChanged<int?> onRoomChanged;

  const _HouseAndRoomPicker({
    required this.student,
    required this.houseId,
    required this.roomId,
    required this.onHouseChanged,
    required this.onRoomChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gender = student.gender;
    final provider = gender == 'MALE' ? maleHousesProvider : femaleHousesProvider;

    return LayoutBuilder(builder: (context, c) {
      final narrow = c.maxWidth < 620;
      final houseBox = _HouseDropdown(
        gender: gender,
        provider: provider,
        value: houseId,
        onChanged: onHouseChanged,
      );
      final roomBox = _RoomDropdown(
        houseId: houseId,
        roomId: roomId,
        onRoomChanged: onRoomChanged,
      );
      if (narrow) {
        return Column(
          children: [
            houseBox,
            const SizedBox(height: 12),
            roomBox,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: houseBox),
          const SizedBox(width: 12),
          Expanded(child: roomBox),
        ],
      );
    });
  }
}

class _HouseDropdown extends ConsumerWidget {
  final String? gender;
  final FutureProvider<List<House>> provider;
  final int? value;
  final ValueChanged<int?> onChanged;

  const _HouseDropdown({
    required this.gender,
    required this.provider,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final houses = ref.watch(provider);
    return houses.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (list) {
        if (list.isEmpty) {
          return InputDecorator(
            decoration: const InputDecoration(labelText: 'House'),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppTheme.partial),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No ${gender == 'MALE' ? 'male' : 'female'} houses exist. Create one in Houses.',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.partial,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        }
        return DropdownButtonFormField<int>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText:
                'House (${gender == 'MALE' ? 'Male' : 'Female'} houses only)',
          ),
          items: list
              .map((h) => DropdownMenuItem(
                    value: h.id,
                    child: Text('${h.name}${h.code != null ? ' (${h.code})' : ''}'),
                  ))
              .toList(),
          onChanged: onChanged,
        );
      },
    );
  }
}

class _RoomDropdown extends ConsumerWidget {
  final int? houseId;
  final int? roomId;
  final ValueChanged<int?> onRoomChanged;

  const _RoomDropdown({
    required this.houseId,
    required this.roomId,
    required this.onRoomChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (houseId == null) {
      return const InputDecorator(
        decoration: InputDecoration(labelText: 'Room'),
        child: Text('Select a house first',
            style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
      );
    }
    final allRooms = ref.watch(allRoomsProvider);
    return allRooms.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (rooms) {
        final filtered =
            rooms.where((r) => r.room.houseId == houseId).toList();
        if (filtered.isEmpty) {
          return const InputDecorator(
            decoration: InputDecoration(labelText: 'Room'),
            child: Text('No rooms in this house yet.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
          );
        }
        return DropdownButtonFormField<int>(
          value: roomId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Room'),
          items: filtered.map((r) {
            return DropdownMenuItem<int>(
              value: r.room.id,
              enabled: !r.isFull,
              child: Text(
                '${r.room.roomNumber}  ·  ${r.occupied}/${r.room.maxOccupants}'
                '${r.isFull ? '  — FULL' : '  ·  ${r.available} free'}',
                style: r.isFull
                    ? const TextStyle(color: AppTheme.notPaid)
                    : null,
              ),
            );
          }).toList(),
          onChanged: onRoomChanged,
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.notPaidBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.notPaid, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: AppTheme.notPaid,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

/// -------------------------------------------------------------
/// Allocations table (unchanged except responsive wrapping)
/// -------------------------------------------------------------
class _AllocTable extends ConsumerWidget {
  final List<AllocationView> rows;
  final VoidCallback onChanged;
  final bool active;

  const _AllocTable({
    required this.rows,
    required this.onChanged,
    required this.active,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (rows.isEmpty) {
      return Center(
        child: Text(
            active ? 'No active allocations yet.' : 'No allocation history yet.',
            style: const TextStyle(color: AppTheme.textMuted)),
      );
    }
    return SurfaceBox(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 24,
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
                DataCell(Text(v.studentName,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(v.studentCode)),
                DataCell(Text(v.houseName)),
                DataCell(Text(v.roomNumber)),
                DataCell(Text(active
                    ? a.allocatedAt.split('T').first
                    : (a.endedAt?.split('T').first ?? '—'))),
                if (active)
                  DataCell(Row(
                    children: [
                      IconButton(
                        tooltip: 'Transfer',
                        icon: const Icon(Icons.swap_horiz, size: 20),
                        onPressed: () => _transfer(context, ref, v),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.person_remove_outlined,
                            color: AppTheme.notPaid, size: 20),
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
    final students = ref.read(activeStudentsAllProvider).asData?.value ?? const [];
    String? gender;
    for (final s in students) {
      if (s.id == v.allocation.studentId) gender = s.gender;
    }
    final allRooms = ref.read(allRoomsProvider).asData?.value ?? const [];
    final candidates =
        allRooms.where((r) => r.room.id != v.allocation.roomId && !r.isFull).toList();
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
          width: 420,
          child: DropdownButtonFormField<int>(
            isExpanded: true,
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
      } on GenderMismatchException catch (e) {
        if (context.mounted) _showErr(context, e.message);
      } on RoomFullException catch (e) {
        if (context.mounted) _showErr(context, e.message);
      }
    }
  }

  void _showErr(BuildContext context, String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Transfer failed'),
        content: Text(msg),
      ),
    );
  }

  Future<void> _remove(
      BuildContext context, WidgetRef ref, AllocationView v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from accommodation?'),
        content: Text('Remove ${v.studentName} from ${v.houseName} / ${v.roomNumber}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.notPaid),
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
