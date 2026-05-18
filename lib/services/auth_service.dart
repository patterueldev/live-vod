import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class AuthService {
  Future<bool> login(String email, String password);
  Future<void> logout();
  Future<bool> isAuthenticated();
  Future<bool> register(String email, String password, String name);
}

class MockAuthService implements AuthService {
  static const String _authKey = 'auth_user';

  @override
  Future<bool> login(String email, String password) async {
    // Simulate a login process
    await Future.delayed(const Duration(seconds: 2));
    if (email == 'test@example.com' && password == 'password123') {
      await _saveAuthState(email);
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
    await Future.delayed(const Duration(milliseconds: 500));
    final user = await _getAuthState();
    return user != null;
  }

  @override
  Future<bool> register(String email, String password, String name) async {
    // Simulate a registration process
    await Future.delayed(const Duration(seconds: 2));
    // For the mock, accept any registration except when email is 'taken@example.com'
    if (email != 'taken@example.com') {
      await _saveAuthState(email);
      return true;
    }
    return false;
  }

  /// Persistence helpers using shared_preferences
  Future<void> _saveAuthState(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authKey, email);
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

/// Firebase Authentication Service
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Future<bool> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } on FirebaseAuthException catch (e) {
      print('Firebase login error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('Unexpected error during login: $e');
      return false;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      print('Error during logout: $e');
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    try {
      return _auth.currentUser != null;
    } catch (e) {
      print('Error checking authentication: $e');
      return false;
    }
  }

  @override
  Future<bool> register(String email, String password, String name) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update user's display name
      if (name.isNotEmpty) {
        await userCredential.user?.updateDisplayName(name);
      }

      return true;
    } on FirebaseAuthException catch (e) {
      print('Firebase registration error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('Unexpected error during registration: $e');
      return false;
    }
  }
}