import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/student.dart';
import '../../data/repositories/student_repository.dart';
import '../../state/student_provider.dart';
import '../widgets/ui_kit.dart';
import 'student_form_dialog.dart';

class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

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
      ref.read(studentFilterProvider.notifier).update(
            (f) => f.copyWith(query: v, page: 0),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(studentFilterProvider);
    final page = ref.watch(studentsPageProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Students',
            subtitle: page.asData == null
                ? 'Manage student records'
                : '${page.asData!.value.total} students',
            actions: [
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Register Student'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SurfaceBox(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by ID or name',
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String?>(
                  value: filter.category,
                  hint: const Text('All categories'),
                  items: const [
                    DropdownMenuItem(
                        value: null, child: Text('All categories')),
                    DropdownMenuItem(
                        value: 'FULL_TIME', child: Text('Full-time')),
                    DropdownMenuItem(
                        value: 'DISTANCE', child: Text('Distance')),
                  ],
                  onChanged: (v) => ref
                      .read(studentFilterProvider.notifier)
                      .update((f) => v == null
                          ? f.copyWith(clearCategory: true, page: 0)
                          : f.copyWith(category: v, page: 0)),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('Show inactive'),
                  selected: filter.showInactive,
                  onSelected: (v) => ref
                      .read(studentFilterProvider.notifier)
                      .update((f) =>
                          f.copyWith(showInactive: v, page: 0)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: page.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: const TextStyle(color: AppTheme.notPaid)),
              ),
              data: (p) => _StudentTable(page: p),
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
    ref.invalidate(studentsPageProvider);
    ref.invalidate(activeStudentsAllProvider);
  }
}

class _StudentTable extends ConsumerWidget {
  final StudentPage page;
  const _StudentTable({required this.page});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (page.items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 56, color: AppTheme.textMuted),
            SizedBox(height: 12),
            Text('No students match the current filter.',
                style: TextStyle(color: AppTheme.textMuted)),
          ],
        ),
      );
    }

    final filter = ref.watch(studentFilterProvider);
    final totalPages = ((page.total + filter.pageSize - 1) / filter.pageSize)
        .ceil()
        .clamp(1, 99999);

    return Column(
      children: [
        Expanded(
          child: SurfaceBox(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 24,
                  columns: const [
                    DataColumn(label: Text('Student ID')),
                    DataColumn(label: Text('Full Name')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Accommodation')),
                    DataColumn(label: Text('Registered')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: page.items.map((s) {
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
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: s.isActive
                              ? AppTheme.paidBg
                              : Colors.grey.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          s.isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            color: s.isActive
                                ? AppTheme.paid
                                : AppTheme.textMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      )),
                      DataCell(Row(
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () async {
                              await showDialog(
                                context: context,
                                builder: (_) =>
                                    StudentFormDialog(student: s),
                              );
                              ref.invalidate(studentsPageProvider);
                              ref.invalidate(activeStudentsAllProvider);
                            },
                          ),
                          IconButton(
                            tooltip: s.isActive
                                ? 'Deactivate'
                                : 'Reactivate',
                            icon: Icon(
                              s.isActive
                                  ? Icons.pause_circle_outline
                                  : Icons.play_circle_outline,
                              size: 20,
                              color: s.isActive
                                  ? AppTheme.partial
                                  : AppTheme.paid,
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
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
                'Page ${filter.page + 1} of $totalPages  ·  ${page.total} students',
                style: const TextStyle(fontSize: 12)),
            const Spacer(),
            IconButton(
              onPressed: filter.page == 0
                  ? null
                  : () => ref
                      .read(studentFilterProvider.notifier)
                      .update((f) => f.copyWith(page: f.page - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: filter.page + 1 >= totalPages
                  ? null
                  : () => ref
                      .read(studentFilterProvider.notifier)
                      .update((f) => f.copyWith(page: f.page + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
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
    ref.invalidate(studentsPageProvider);
    ref.invalidate(activeStudentsAllProvider);
  }
}
