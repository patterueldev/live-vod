# Authentication Flow

This document explains how authentication works in the THE Free TV app, including state management, persistence, and routing.

## Overview

The app uses a **Riverpod-based state management** system with **GoRouter** for navigation. Authentication state is centralized, persistent across app restarts, and automatically triggers route redirects when it changes.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                      MainApp (ConsumerWidget)               │
│  - Creates router once                                      │
│  - Watches authNotifierProvider                            │
│  - Notifies AuthRefreshNotifier on auth changes            │
└─────────────────────────────────────────────────────────────┘
                              │
                              ├──────────────────────┐
                              │                      │
                    ┌─────────▼──────────┐  ┌───────▼──────────┐
                    │   GoRouter         │  │ AuthRefreshNotif │
                    │ - redirect()       │  │   - notifies on  │
                    │ - reads auth state │  │   auth changes   │
                    └─────────┬──────────┘  └──────────────────┘
                              │
              ┌───────────────┼───────────────┐
              │               │               │
         ┌────▼────┐  ┌──────▼──────┐  ┌────▼────┐
         │ Splash  │  │  Login      │  │Dashboard│
         │ Screen  │  │  Screen     │  │ Screen  │
         └────┬────┘  └──────┬──────┘  └────┬────┘
              │              │              │
              │ authInit     │ login()      │ logout()
              │ completed    │ register()   │
              │              │              │
              └──────────────┼──────────────┘
                             │
                    ┌────────▼────────┐
                    │  AuthNotifier   │
                    │ - state: bool   │
                    │ - initialize()  │
                    │ - login()       │
                    │ - register()    │
                    │ - logout()      │
                    └────────┬────────┘
                             │
                    ┌────────▼─────────┐
                    │  MockAuthService │
                    │ - SharedPrefs    │
                    │ - persistence    │
                    └──────────────────┘
```

## Components

### 1. **AuthNotifier** (`lib/providers/auth_provider.dart`)

A `StateNotifier<bool>` that manages authentication state.

```dart
class AuthNotifier extends StateNotifier<bool> {
  Future<void> initialize() async { }      // Check if logged in on app start
  Future<bool> login(...) async { }        // Authenticate user
  Future<bool> register(...) async { }     // Create new account
  Future<void> logout() async { }          // Clear auth state
}
```

**Key Methods:**
- `initialize()`: Called at app startup, checks persistent storage for existing session
- `login()`: Authenticates and updates state to `true`
- `logout()`: Clears auth and updates state to `false`

**State Values:**
- `true` = User is authenticated
- `false` = User is not authenticated

### 2. **AuthService** (`lib/services/auth_service.dart`)

Abstract interface with `MockAuthService` implementation.

```dart
abstract class AuthService {
  Future<bool> isAuthenticated();
  Future<bool> login(String username, String password);
  Future<void> logout();
  Future<bool> register(...);
}
```

**MockAuthService Features:**
- Uses `SharedPreferences` for persistence (key: `auth_user`)
- Test credentials: username=`admin`, password=`password`
- Rejects registration for username=`taken`
- Simulates 1-3 second delays for realistic UX

### 3. **Providers** (`lib/providers/auth_provider.dart`)

Three Riverpod providers manage authentication:

```dart
// Provides the authentication service instance
final authServiceProvider = Provider<AuthService>(...);

// Global auth state (true/false)
final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>(...);

// Signals when initial auth check completes
final authInitializedProvider = FutureProvider<void>(...);
```

### 4. **GoRouter with Dynamic Redirect** (`lib/config/app_router.dart`)

The router is created **once** at app startup and reuses the same instance. It reads auth state dynamically at redirect time.

```dart
class AppRouter {
  static GoRouter buildRouter(
    GlobalKey<NavigatorState> navigatorKey,
    AuthRefreshNotifier refreshNotifier,
  ) {
    return GoRouter(
      refreshListenable: refreshNotifier,  // Notified when auth changes
      redirect: (context, state) {
        final isAuth = container.read(authNotifierProvider);
        
        // Dynamic redirect logic based on current auth state
        if (!isAuth && state.location == '/dashboard') return '/login';
        if (isAuth && state.location == '/login') return '/dashboard';
        return null;
      },
    );
  }
}
```

### 5. **AuthRefreshNotifier** (`lib/main.dart`)

A `ChangeNotifier` that tells GoRouter to re-evaluate redirects.

```dart
class AuthRefreshNotifier extends ChangeNotifier {
  void onAuthStateChanged() {
    notifyListeners();  // Triggers GoRouter's redirect()
  }
}
```

## Authentication Flow

### App Startup

```
1. main() runs, creates ProviderScope
2. MainApp ConsumerWidget builds
3. GoRouter created once (reused forever)
4. MaterialApp.router displays initial route '/'
5. SplashScreen shown
```

### Initial Auth Check (Splash Screen)

```
1. SplashScreen builds
2. ref.listen(authInitializedProvider) watches for auth check completion
3. authInitializedProvider FutureProvider reads from provider and calls:
   - authNotifierProvider.notifier.initialize()
   - Which calls authService.isAuthenticated()
   - Which checks SharedPreferences for stored username
4. Wait 1-3 seconds (simulated delay)
5. authInitializedProvider transitions from AsyncLoading → AsyncValue
6. ref.listen listener detects state change
7. SplashScreen reads authNotifierProvider (true/false)
8. context.go('/dashboard') or context.go('/login')
9. GoRouter navigates without redirect loop
```

**Key Detail:** SplashScreen uses **state transition detection** - only navigates when transitioning from `loading → data`, preventing multiple navigation attempts.

### User Login

```
1. User enters credentials on LoginScreen
2. User taps "Login" button
3. LoginScreen calls authNotifierProvider.notifier.login(username, password)
4. AuthNotifier calls authService.login()
   - Validates credentials
   - Saves to SharedPreferences
   - Returns true/false
5. AuthNotifier updates state to true
6. StateNotifier notifies listeners
7. MainApp's ref.listen catches state change
8. MainApp calls authRefreshNotifier.onAuthStateChanged()
9. AuthRefreshNotifier.notifyListeners() called
10. GoRouter detects refreshListenable changed
11. GoRouter re-evaluates redirect()
12. redirect() reads authNotifierProvider = true
13. Current location is '/login', user is authenticated
14. redirect() returns '/dashboard'
15. GoRouter navigates to /dashboard
```

### User Logout

```
1. User taps logout in Dashboard
2. Confirmation dialog shown
3. On confirm, calls authNotifierProvider.notifier.logout()
4. AuthNotifier calls authService.logout()
   - Clears SharedPreferences
   - 1 second delay
5. AuthNotifier updates state to false
6. (Same flow as login steps 6-15, but redirects to '/login')
```

## Persistence

Authentication is persisted using `shared_preferences` package.

**Storage:**
- Key: `auth_user`
- Value: username (string)
- Device local storage (survives app restarts)

**Check on startup:**
```dart
// authService.isAuthenticated() checks:
final prefs = await SharedPreferences.getInstance();
final username = prefs.getString('auth_user');
return username != null;  // true if stored, false otherwise
```

## Router Routes

| Route | Component | Auth Required | Redirect When Auth Changes |
|-------|-----------|---------------|-----------------------------|
| `/` | SplashScreen | No | Stays on splash (handles own nav) |
| `/login` | LoginScreen | No | → `/dashboard` if authenticated |
| `/register` | RegisterScreen | No | → `/dashboard` if authenticated |
| `/dashboard` | DashboardScreen | **Yes** | → `/login` if not authenticated |

## Key Design Decisions

### 1. **Router Created Once**
The router is not recreated when auth state changes. This prevents GoRouter from resetting to the initial location. Instead:
- Router is created in MainApp's build() (not in a Consumer watching auth)
- Same router instance is reused for entire app lifetime
- Auth changes trigger redirect re-evaluation via `refreshListenable`

### 2. **Dynamic Redirect Logic**
The redirect() function reads auth state **at evaluation time**, not at router creation time.

```dart
// ✅ CORRECT: Reads current state when redirect runs
redirect: (context, state) {
  final isAuth = container.read(authNotifierProvider);  // Current state
  // ...
}

// ❌ WRONG: Reads state when router created, becomes stale
final isAuth = ref.watch(authNotifierProvider);
final router = GoRouter(redirect: ...);
```

### 3. **Splash Screen Navigation**
SplashScreen doesn't use GoRouter's redirect logic. Instead:
- It waits for authInitializedProvider to complete
- Manually calls context.go() to specific routes
- This prevents redirect loops that happen when both splash AND redirect try to navigate

### 4. **State Transition Detection**
SplashScreen only navigates when **transitioning** from loading to data:

```dart
ref.listen(authInitializedProvider, (previous, next) {
  final wasLoading = previous?.isLoading ?? true;
  final isNowData = next.hasValue;
  
  if (wasLoading && isNowData) {  // Only when transitioning
    // Navigate
  }
});
```

This prevents the listener from firing on every rebuild.

## Testing the Flow

### Test Case 1: Fresh Install (No Prior Auth)
```
1. Install and run app
2. SplashScreen shows for ~1 second
3. Auto-redirects to /login
4. ✅ Expected
```

**How to test:**
```bash
flutter run
# Or clear app data:
# iOS: In simulator, Device > Erase All Content and Settings
# Android: adb shell pm clear com.example.live_vod
```

### Test Case 2: Login
```
1. On LoginScreen, enter: admin / password
2. Tap "Login"
3. Shows loading dialog
4. ✅ Auto-redirects to /dashboard
5. Dashboard shows user logged in
```

### Test Case 3: Persistent Auth
```
1. Login (previous test)
2. Kill app (Cmd+C in terminal)
3. Run app again
4. SplashScreen shows
5. ✅ Auto-redirects directly to /dashboard
6. No re-login needed
```

### Test Case 4: Logout
```
1. On DashboardScreen, tap menu → Logout
2. Confirm logout
3. ✅ Auto-redirects to /login
4. Login again, credentials still work
```

### Test Case 5: Protected Route
```
1. On LoginScreen, manually type: /dashboard in url bar
2. ✅ Redirect to /login (route is protected)
```

**Note:** GoRouter doesn't have URL bar in mobile, so manually test by:
```dart
// In a widget
context.go('/dashboard');  // While not authenticated
// Should redirect to /login
```

## Debugging Tips

### Enable Debug Logging
All auth-related operations print to console:

```
DEBUG [Router] Redirect: location=/login, isAuth=false
DEBUG [Main] Auth state changed from false to true, notifying router
DEBUG [Router] Auth state changed to true, triggering redirect evaluation
DEBUG [Router] Redirecting to /dashboard (already authenticated)
```

### Common Issues

**Issue: Stuck on splash screen**
- AuthService `isAuthenticated()` has 3-second delay
- Wait 3 seconds before expecting navigation
- Check logs for "Auth completed" message

**Issue: Login doesn't redirect**
- Ensure AuthRefreshNotifier is being notified
- Check logs for "Auth state changed" message
- Verify redirect() logic is returning correct route

**Issue: Redirect loops**
- Don't recreate GoRouter on auth state changes
- Don't call redirect() from SplashScreen
- Use state transition detection in listeners

## Related Files

- [lib/providers/auth_provider.dart](../lib/providers/auth_provider.dart) - State management
- [lib/services/auth_service.dart](../lib/services/auth_service.dart) - Auth logic
- [lib/config/app_router.dart](../lib/config/app_router.dart) - Router configuration
- [lib/screens/splash_screen.dart](../lib/screens/splash_screen.dart) - Initial auth check
- [lib/main.dart](../lib/main.dart) - Router creation and refresh notification
