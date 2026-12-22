import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/student.dart';
import '../../state/student_provider.dart';
import 'student_form_dialog.dart';

class StudentsScreen extends ConsumerWidget {
  const StudentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(studentFilterProvider);
    final students = ref.watch(studentsProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Students',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Register Student'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search by ID or name',
                  ),
                  onChanged: (v) => ref
                      .read(studentFilterProvider.notifier)
                      .update((f) => f.copyWith(query: v)),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String?>(
                value: filter.category,
                hint: const Text('All categories'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All categories')),
                  DropdownMenuItem(
                      value: 'FULL_TIME', child: Text('Full-time')),
                  DropdownMenuItem(value: 'DISTANCE', child: Text('Distance')),
                ],
                onChanged: (v) => ref
                    .read(studentFilterProvider.notifier)
                    .update((f) => v == null
                        ? f.copyWith(clearCategory: true)
                        : f.copyWith(category: v)),
              ),
              const SizedBox(width: 12),
              FilterChip(
                label: const Text('Show inactive'),
                selected: filter.showInactive,
                onSelected: (v) => ref
                    .read(studentFilterProvider.notifier)
                    .update((f) => f.copyWith(showInactive: v)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: students.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                  child: Text('Error: $e', style: const TextStyle(color: Colors.red))),
              data: (list) => _StudentTable(list: list),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref,
      {Student? student}) async {
    await showDialog(
      context: context,
      builder: (_) => StudentFormDialog(student: student),
    );
    ref.invalidate(studentsProvider);
  }
}

class _StudentTable extends ConsumerWidget {
  final List<Student> list;
  const _StudentTable({required this.list});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (list.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.black26),
            SizedBox(height: 8),
            Text('No students match the current filter.'),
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
              DataColumn(label: Text('Student ID')),
              DataColumn(label: Text('Full name')),
              DataColumn(label: Text('Category')),
              DataColumn(label: Text('Phone')),
              DataColumn(label: Text('Accommodation')),
              DataColumn(label: Text('Registered')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: list.map((s) {
              return DataRow(cells: [
                DataCell(Text(s.studentId,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(s.fullName)),
                DataCell(Text(s.categoryLabel)),
                DataCell(Text(s.phone ?? '—')),
                DataCell(Text(s.accommodationLabel)),
                DataCell(Text(s.registrationDate)),
                DataCell(Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: s.isActive
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: s.isActive
                          ? Colors.green.shade700
                          : Colors.black54,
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
                          builder: (_) => StudentFormDialog(student: s),
                        );
                        ref.invalidate(studentsProvider);
                      },
                    ),
                    IconButton(
                      tooltip: s.isActive ? 'Deactivate' : 'Reactivate',
                      icon: Icon(
                        s.isActive
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        color: s.isActive ? Colors.orange : Colors.green,
                      ),
                      onPressed: () => _toggleActive(context, ref, s),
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

  Future<void> _toggleActive(
      BuildContext context, WidgetRef ref, Student s) async {
    final repo = ref.read(studentRepositoryProvider);
    if (s.isActive) {
      final hasAlloc = await repo.hasActiveAllocation(s.id);
      if (!context.mounted) return;
      if (hasAlloc) {
        showDialog(
          context: context,
          builder: (_) => const AlertDialog(
            title: Text('Cannot deactivate'),
            content: Text(
                'This student has an active room allocation. Remove the allocation first.'),
          ),
        );
        return;
      }
    }
    await repo.setActive(s.id, !s.isActive);
    ref.invalidate(studentsProvider);
  }
}
