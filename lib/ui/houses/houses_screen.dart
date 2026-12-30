import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/house.dart';
import '../../state/house_provider.dart';
import '../widgets/ui_kit.dart';
import 'house_form_dialog.dart';

class HousesScreen extends ConsumerWidget {
  const HousesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final houses = ref.watch(housesProvider);
    final filter = ref.watch(houseGenderFilterProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Houses',
            subtitle: 'Manage accommodation houses and gender classification',
            actions: [
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Add House'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SurfaceBox(
            child: Row(
              children: [
                const Text('Show:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(width: 12),
                _FilterChip(
                  label: 'All',
                  selected: filter == null,
                  onTap: () => ref
                      .read(houseGenderFilterProvider.notifier)
                      .state = null,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Male',
                  icon: Icons.male,
                  selected: filter == 'MALE',
                  color: AppTheme.blue,
                  onTap: () => ref
                      .read(houseGenderFilterProvider.notifier)
                      .state = 'MALE',
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Female',
                  icon: Icons.female,
                  selected: filter == 'FEMALE',
                  color: const Color(0xFFDB2777),
                  onTap: () => ref
                      .read(houseGenderFilterProvider.notifier)
                      .state = 'FEMALE',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: houses.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                  child: Text('Error: $e',
                      style: const TextStyle(color: AppTheme.notPaid))),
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
    ref.invalidate(maleHousesProvider);
    ref.invalidate(femaleHousesProvider);
    ref.invalidate(unclassifiedHousesProvider);
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Color color;
  const _FilterChip({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
    this.color = AppTheme.blue,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? color : AppTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: selected ? color : AppTheme.textMuted),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: TextStyle(
                    color: selected ? color : AppTheme.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5)),
          ],
        ),
      ),
    );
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
            Icon(Icons.home_work_outlined, size: 56, color: AppTheme.textMuted),
            SizedBox(height: 12),
            Text('No houses match the filter.',
                style: TextStyle(color: AppTheme.textMuted)),
          ],
        ),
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
              DataColumn(label: Text('House')),
              DataColumn(label: Text('Gender')),
              DataColumn(label: Text('Code')),
              DataColumn(label: Text('Rooms'), numeric: true),
              DataColumn(label: Text('Beds'), numeric: true),
              DataColumn(label: Text('Occupied'), numeric: true),
              DataColumn(label: Text('Available'), numeric: true),
              DataColumn(label: Text('Actions')),
            ],
            rows: list.map((s) {
              final h = s.house;
              return DataRow(cells: [
                DataCell(Text(h.name,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(_GenderBadge(gender: h.gender)),
                DataCell(Text(h.code ?? '—')),
                DataCell(Text('${s.roomCount}')),
                DataCell(Text('${s.totalBeds}')),
                DataCell(Text('${s.occupiedBeds}')),
                DataCell(Text('${s.availableBeds}')),
                DataCell(Row(
                  children: [
                    IconButton(
                      tooltip: 'Open rooms',
                      icon: const Icon(Icons.meeting_room_outlined, size: 20),
                      onPressed: () {
                        ref.read(selectedHouseIdProvider.notifier).state = h.id;
                        ref.read(openRoomsForHouseProvider.notifier).state = h.id;
                      },
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) => HouseFormDialog(house: h),
                        );
                        ref.invalidate(housesProvider);
                        ref.invalidate(maleHousesProvider);
                        ref.invalidate(femaleHousesProvider);
                        ref.invalidate(unclassifiedHousesProvider);
                      },
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.notPaid, size: 20),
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
              '"${s.house.name}" still has $active active allocation(s).'),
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
            style: FilledButton.styleFrom(backgroundColor: AppTheme.notPaid),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.delete(s.house.id);
      ref.invalidate(housesProvider);
      ref.invalidate(maleHousesProvider);
      ref.invalidate(femaleHousesProvider);
      ref.invalidate(unclassifiedHousesProvider);
    }
  }
}

class _GenderBadge extends StatelessWidget {
  final String? gender;
  const _GenderBadge({this.gender});

  @override
  Widget build(BuildContext context) {
    if (gender == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.partialBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text('Unclassified',
            style: TextStyle(
                color: AppTheme.partial,
                fontWeight: FontWeight.w700,
                fontSize: 11.5)),
      );
    }
    final isMale = gender == 'MALE';
    final color = isMale ? AppTheme.blue : const Color(0xFFDB2777);
    final bg = isMale
        ? AppTheme.blue.withOpacity(0.12)
        : const Color(0xFFDB2777).withOpacity(0.12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isMale ? Icons.male : Icons.female, size: 14, color: color),
          const SizedBox(width: 4),
          Text(isMale ? 'Male' : 'Female',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w700, fontSize: 11.5)),
        ],
      ),
    );
  }
}
