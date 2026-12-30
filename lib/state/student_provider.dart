import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/student.dart';
import '../data/repositories/student_repository.dart';

final studentRepositoryProvider = Provider((_) => StudentRepository());

class StudentFilter {
  final String query;
  final String? category;
  final bool showInactive;
  final int page;
  final int pageSize;

  const StudentFilter({
    this.query = '',
    this.category,
    this.showInactive = false,
    this.page = 0,
    this.pageSize = 25,
  });

  StudentFilter copyWith({
    String? query,
    String? category,
    bool clearCategory = false,
    bool? showInactive,
    int? page,
  }) =>
      StudentFilter(
        query: query ?? this.query,
        category: clearCategory ? null : (category ?? this.category),
        showInactive: showInactive ?? this.showInactive,
        page: page ?? this.page,
        pageSize: pageSize,
      );
}

final studentFilterProvider =
    StateProvider<StudentFilter>((_) => const StudentFilter());

final studentsPageProvider =
    FutureProvider.autoDispose<StudentPage>((ref) async {
  final f = ref.watch(studentFilterProvider);
  return ref.watch(studentRepositoryProvider).list(
        query: f.query,
        category: f.category,
        active: f.showInactive ? null : true,
        limit: f.pageSize,
        offset: f.page * f.pageSize,
      );
});

final activeStudentsAllProvider = FutureProvider<List<Student>>((ref) async {
  return ref.watch(studentRepositoryProvider).all();
});

/// Backwards-compatible alias.
final studentsProvider = activeStudentsAllProvider;

/// ---- Room Allocation search ----

final studentSearchQueryProvider = StateProvider<String>((_) => '');

final studentSearchResultsProvider =
    FutureProvider.autoDispose<List<Student>>((ref) async {
  final q = ref.watch(studentSearchQueryProvider);
  if (q.trim().isEmpty) return [];
  return ref.watch(studentRepositoryProvider).search(q, limit: 20);
});
