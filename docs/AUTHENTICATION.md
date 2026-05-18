# Authentication Flow

This document explains how authentication works in the THE Free TV app, including state management, persistence, and routing.

## Overview

The app uses a **Riverpod-based state management** system with **GoRouter** for navigation. Authentication state is centralized, persistent across app restarts, and automatically triggers route redirects when it changes.

## Architecture Diagram

```mermaid
graph TD
    MainApp["MainApp<br/>(ConsumerWidget)<br/>- Creates router once<br/>- Watches authNotifierProvider<br/>- Notifies AuthRefreshNotifier"]
    
    MainApp -->|triggers refresh| GoRouter["GoRouter<br/>- redirect()<br/>- reads auth state"]
    MainApp -->|triggers| AuthRefresh["AuthRefreshNotifier<br/>- notifies on auth changes"]
    
    GoRouter -->|navigates to| Splash["SplashScreen<br/>Checks auth status"]
    GoRouter -->|navigates to| Login["LoginScreen<br/>User authentication"]
    GoRouter -->|navigates to| Dashboard["DashboardScreen<br/>Authenticated user area"]
    
    Splash -->|calls| AuthNotifier["AuthNotifier<br/>state: bool<br/>- initialize()<br/>- login()<br/>- register()<br/>- logout()"]
    Login -->|calls| AuthNotifier
    Dashboard -->|calls| AuthNotifier
    
    AuthNotifier -->|uses| AuthService["MockAuthService<br/>- SharedPreferences<br/>- persistence<br/>- 1-3s delays"]
    
    AuthRefresh -->|watches| AuthNotifier
    AuthService -->|updates| AuthNotifier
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

```mermaid
sequenceDiagram
    participant main
    participant ProviderScope
    participant MainApp
    participant GoRouter
    participant SplashScreen
    
    main->>ProviderScope: creates
    ProviderScope->>MainApp: builds
    MainApp->>GoRouter: creates (once)
    GoRouter->>SplashScreen: navigates to /
    SplashScreen->>SplashScreen: shows loading & animation
```

### Initial Auth Check (Splash Screen)

```mermaid
sequenceDiagram
    participant Splash as SplashScreen
    participant Listen as ref.listen()
    participant Provider as authInitializedProvider
    participant Notifier as AuthNotifier
    participant Service as AuthService
    participant Prefs as SharedPreferences
    
    Splash->>Listen: setup listener in build()
    Listen->>Provider: watch for completion
    Provider->>Notifier: call initialize()
    Notifier->>Service: call isAuthenticated()
    Service->>Prefs: check stored username
    Prefs-->>Service: return username or null
    Service-->>Notifier: return bool
    Note over Notifier: Wait 1-3 seconds
    Notifier-->>Provider: state updated
    Provider->>Listen: state transition detected (loading→data)
    Listen->>Splash: read authNotifierProvider
    alt authenticated
        Splash->>Splash: context.go('/dashboard')
    else not authenticated
        Splash->>Splash: context.go('/login')
    end
```

**Key Detail:** SplashScreen uses **state transition detection** - only navigates when transitioning from `loading → data`, preventing multiple navigation attempts.

### User Login

```mermaid
sequenceDiagram
    participant User
    participant LoginScreen
    participant Notifier as AuthNotifier
    participant Service as AuthService
    participant MainApp
    participant Router as GoRouter
    
    User->>LoginScreen: enters credentials & taps Login
    LoginScreen->>Notifier: call login(username, password)
    Notifier->>Service: call login()
    Service->>Service: validate credentials
    Service->>Service: save to SharedPreferences
    Service-->>Notifier: return true
    Notifier->>Notifier: update state to true
    Notifier-->>MainApp: notify listeners (state changed)
    MainApp->>MainApp: ref.listen catches change
    MainApp->>Router: authRefreshNotifier.onAuthStateChanged()
    Router->>Router: re-evaluate redirect()
    Router->>Router: read authNotifierProvider = true
    Router->>Router: current location = /login
    Router->>Router: return /dashboard
    Router->>LoginScreen: navigate to /dashboard
```

### User Logout

```mermaid
sequenceDiagram
    participant User
    participant Dashboard
    participant Dialog as Confirmation Dialog
    participant Notifier as AuthNotifier
    participant Service as AuthService
    participant MainApp
    participant Router as GoRouter
    
    User->>Dashboard: tap logout menu
    Dashboard->>Dialog: show confirmation
    User->>Dialog: confirm logout
    Dialog->>Notifier: call logout()
    Notifier->>Service: call logout()
    Service->>Service: clear SharedPreferences
    Note over Service: 1 second delay
    Service-->>Notifier: complete
    Notifier->>Notifier: update state to false
    Notifier-->>MainApp: notify listeners (state changed)
    MainApp->>Router: authRefreshNotifier.onAuthStateChanged()
    Router->>Router: re-evaluate redirect()
    Router->>Router: read authNotifierProvider = false
    Router->>Router: current location = /dashboard
    Router->>Router: return /login
    Router->>Dashboard: navigate to /login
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
