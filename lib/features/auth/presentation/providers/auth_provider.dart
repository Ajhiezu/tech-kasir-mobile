import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository());

// Session state: null = not logged in, Map = logged in user info
final authSessionProvider =
    StateNotifierProvider<AuthSessionNotifier, Map<String, String>?>(
  (ref) => AuthSessionNotifier(ref.read(authRepositoryProvider)),
);

class AuthSessionNotifier extends StateNotifier<Map<String, String>?> {
  final AuthRepository _repo;
  AuthSessionNotifier(this._repo) : super(null) {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final session = await _repo.getSavedSession();
    state = session;
  }

  Future<bool> login(String email, String password) async {
    final user = await _repo.login(email, password);
    if (user == null) return false;
    state = {'id': user.id, 'name': user.name, 'email': user.email};
    return true;
  }

  Future<void> logout() async {
    await _repo.logout();
    state = null;
  }

  bool get isLoggedIn => state != null;
}
