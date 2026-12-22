import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/student.dart';
import '../data/repositories/student_repository.dart';

final studentRepositoryProvider = Provider((_) => StudentRepository());

class StudentFilter {
  final String query;
  final String? category;
  final bool showInactive;

  const StudentFilter({
    this.query = '',
    this.category,
    this.showInactive = false,
  });

  StudentFilter copyWith({
    String? query,
    String? category,
    bool clearCategory = false,
    bool? showInactive,
  }) =>
      StudentFilter(
        query: query ?? this.query,
        category: clearCategory ? null : (category ?? this.category),
        showInactive: showInactive ?? this.showInactive,
      );
}

final studentFilterProvider =
    StateProvider<StudentFilter>((_) => const StudentFilter());

final studentsProvider = FutureProvider<List<Student>>((ref) async {
  final f = ref.watch(studentFilterProvider);
  return ref.watch(studentRepositoryProvider).list(
        query: f.query,
        category: f.category,
        active: f.showInactive ? null : true,
      );
});
