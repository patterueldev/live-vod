
import 'package:shared_preferences/shared_preferences.dart';

abstract class AuthService {
  Future<bool> login(String username, String password);
  Future<void> logout();
  Future<bool> isAuthenticated();
  Future<bool> register(String username, String password, String name, String email);
}

class MockAuthService implements AuthService {
  static const String _authKey = 'auth_user';

  @override
  Future<bool> login(String username, String password) async {
    // Simulate a login process
    await Future.delayed(const Duration(seconds: 2));
    if (username == 'admin' && password == 'password') {
      await _saveAuthState(username);
      return true;
    }
    return false;
  }

  @override
  Future<void> logout() async {
    // Simulate a logout process
    await Future.delayed(const Duration(seconds: 1));
    await _clearAuthState();
  }

  @override
  Future<bool> isAuthenticated() async {
    // Simulate checking authentication status
    await Future.delayed(const Duration(seconds: 3));
    final user = await _getAuthState();
    return user != null;
  }

  @override
  Future<bool> register(String username, String password, String name, String email) async {
    // Simulate a registration process
    await Future.delayed(const Duration(seconds: 2));
    // For the mock, accept any registration except when username is 'taken'
    if (username != 'taken') {
      await _saveAuthState(username);
      return true;
    }
    return false;
  }

  /// Persistence helpers using shared_preferences
  Future<void> _saveAuthState(String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authKey, username);
  }

  Future<void> _clearAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authKey);
  }

  Future<String?> _getAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_authKey);
  }
}