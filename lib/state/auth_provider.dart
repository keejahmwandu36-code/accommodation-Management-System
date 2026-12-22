import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/administrator.dart';
import '../data/repositories/auth_repository.dart';

class AuthState {
  final Administrator? admin;
  const AuthState({this.admin});
  bool get isAuthenticated => admin != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  Future<String?> login(String username, String password) async {
    final repo = AuthRepository();
    try {
      final admin = await repo.login(username, password);
      if (admin == null) return 'Invalid username or password';
      state = AuthState(admin: admin);
      return null;
    } catch (e) {
      return 'Login error: $e';
    }
  }

  void logout() => state = const AuthState();
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());
