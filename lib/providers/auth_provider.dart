import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => MockAuthService());

class AuthNotifier extends StateNotifier<bool> {
  final AuthService _service;

  AuthNotifier(this._service) : super(false);

  Future<void> initialize() async {
    final loggedIn = await _service.isAuthenticated();
    state = loggedIn;
  }

  Future<bool> login(String username, String password) async {
    final ok = await _service.login(username, password);
    state = ok;
    return ok;
  }

  Future<bool> register(String username, String password, String name, String email) async {
    final ok = await _service.register(username, password, name, email);
    if (ok) state = true;
    return ok;
  }

  Future<void> logout() async {
    await _service.logout();
    state = false;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  final svc = ref.read(authServiceProvider);
  return AuthNotifier(svc);
});

/// Provider that signals when auth initialization is complete
final authInitializedProvider = FutureProvider<void>((ref) async {
  final auth = ref.read(authNotifierProvider.notifier);
  await auth.initialize();
});
