import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Used by the shell to switch sections from anywhere (e.g. dashboard quick actions).
final shellIndexProvider = StateProvider<int>((_) => 0);
