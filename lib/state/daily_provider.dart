import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/daily_stay.dart';
import '../data/repositories/daily_repository.dart';

final dailyRepositoryProvider = Provider((_) => DailyRepository());

final dailyStaysProvider = FutureProvider<List<DailyStayView>>((ref) async {
  return ref.watch(dailyRepositoryProvider).list();
});
