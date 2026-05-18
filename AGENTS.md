# AGENTS.md - Project Navigation Guide

This file helps AI agents and developers understand the project structure and quickly find the relevant documentation.

## Project Overview

**THE Free TV** is a Flutter authentication app demonstrating:
- ✅ Riverpod state management
- ✅ GoRouter navigation with auth-based redirects
- ✅ Persistent authentication (SharedPreferences)
- ✅ Proper separation of concerns (SOLID principles)
- ✅ Dark theme with consistent styling

## Core Architecture

The app centers around **three main pillars**:

### 1. **Authentication State Management** 
   - **Primary Doc:** [docs/AUTHENTICATION.md](./docs/AUTHENTICATION.md)
   - **Key Files:** 
     - `lib/providers/auth_provider.dart` - State management with Riverpod
     - `lib/services/auth_service.dart` - Auth logic and persistence
   - **For AI Agents:** Read this before modifying auth flow, adding login methods, or changing persistence
   - **Topics Covered:** State flow, persistence, auth checks, login/logout/register

### 2. **Splash Screen & Initial Navigation**
   - **Primary Doc:** [docs/SPLASH_SCREEN.md](./docs/SPLASH_SCREEN.md)
   - **Key Files:**
     - `lib/screens/splash_screen.dart` - Splash implementation with animation
   - **For AI Agents:** Read this before changing app startup behavior, animation, or initial auth check
   - **Topics Covered:** Animation, auth initialization, navigation timing, state transitions

### 3. **Router Configuration**
   - **Primary Doc:** [docs/AUTHENTICATION.md](./docs/AUTHENTICATION.md#gorouter-with-dynamic-redirect) (section)
   - **Key Files:**
     - `lib/config/app_router.dart` - Route definitions and redirect logic
     - `lib/main.dart` - Router creation and refresh notification
   - **For AI Agents:** Read this before adding new routes, changing redirect logic, or modifying routing behavior
   - **Topics Covered:** Route protection, dynamic redirects, refresh mechanism, route definitions

## Quick Decision Tree

**Use this to find the right documentation:**

```
Are you working on...

├─ AUTHENTICATION (login, logout, register, auth state)?
│  └─ Read: docs/AUTHENTICATION.md
│  └─ Key Files: lib/providers/auth_provider.dart, lib/services/auth_service.dart
│
├─ SPLASH SCREEN (startup, animation, initial auth check)?
│  └─ Read: docs/SPLASH_SCREEN.md
│  └─ Key Files: lib/screens/splash_screen.dart
│
├─ ROUTING or NAVIGATION (new routes, redirects, route protection)?
│  └─ Read: docs/AUTHENTICATION.md (Router section)
│  └─ Key Files: lib/config/app_router.dart, lib/main.dart
│
├─ UI SCREENS (login screen, dashboard, register)?
│  └─ Key Files: lib/screens/*.dart
│  └─ Note: No dedicated doc yet - review screen code directly
│
├─ STYLING or THEME?
│  └─ Key Files: lib/config/app_theme.dart
│  └─ Note: No dedicated doc yet - review theme code directly
│
└─ Something else?
   └─ Check docs/* directory for relevant guides
```

## Project Structure

```
live-vod/
├── docs/                          # Documentation for AI agents and developers
│   ├── AUTHENTICATION.md          # How auth state, persistence, and routing work
│   └── SPLASH_SCREEN.md           # Splash screen behavior and animation
│
├── lib/
│   ├── main.dart                  # App entry point, router creation, auth refresh
│   ├── config/                    # Configuration extracted for SOLID principles
│   │   ├── app_router.dart        # Route definitions and redirect logic
│   │   └── app_theme.dart         # Dark theme configuration
│   ├── providers/                 # Riverpod state management
│   │   └── auth_provider.dart     # Auth state, notifier, and providers
│   ├── services/                  # Business logic layer
│   │   └── auth_service.dart      # Auth implementation (MockAuthService)
│   └── screens/                   # UI layer
│       ├── splash_screen.dart     # Initial screen with auth check
│       ├── login_screen.dart      # Login form
│       ├── register_screen.dart   # Registration form
│       └── dashboard.dart         # Authenticated user area
│
├── test/                          # Tests
│   └── widget_test.dart           # Widget test setup
│
├── pubspec.yaml                   # Dependencies
└── AGENTS.md                      # This file
```

## Key Concepts

### State Management Pattern

```
User Action (login/logout)
        ↓
AuthNotifier.login/logout() called
        ↓
State updated (true/false)
        ↓
authNotifierProvider listeners notified
        ↓
MainApp watches this change
        ↓
AuthRefreshNotifier.onAuthStateChanged() called
        ↓
GoRouter.redirect() re-evaluated
        ↓
User automatically redirected to appropriate screen
```

### Navigation Safeguards

Three mechanisms prevent redirect loops:

1. **Router created once** - Not recreated on auth state changes
2. **Dynamic redirect logic** - Reads current auth state at evaluation time, not at creation time
3. **Splash handles own navigation** - Uses state transition detection to navigate exactly once

### Persistence

Authentication persists using `SharedPreferences`:
- Stored as: `key='auth_user'`, `value=username`
- Checked on app startup via `authInitializedProvider`
- Survives app restart and process termination

## For AI Agents: Common Tasks

### Task: Add a New Auth Method (e.g., Social Login)

1. Read: [docs/AUTHENTICATION.md](./docs/AUTHENTICATION.md#components)
2. Modify: `lib/services/auth_service.dart` - Add method to abstract interface
3. Modify: `lib/providers/auth_provider.dart` - Add method to AuthNotifier
4. Modify: UI screen (login_screen.dart) - Add button and call new method
5. Test: Follow test cases in AUTHENTICATION.md

### Task: Change Splash Animation

1. Read: [docs/SPLASH_SCREEN.md](./docs/SPLASH_SCREEN.md#animation)
2. Modify: `lib/screens/splash_screen.dart` - Update AnimationController duration/curve and FadeTransition widget
3. Test: Run `flutter run` and visually verify animation

### Task: Add a Protected Route (e.g., Settings)

1. Read: [docs/AUTHENTICATION.md](./docs/AUTHENTICATION.md#router-routes)
2. Create: `lib/screens/settings_screen.dart` (new screen)
3. Modify: `lib/config/app_router.dart` - Add GoRoute and redirect logic
4. Test: Try accessing route while unauthenticated, should redirect to login

### Task: Change Auth Persistence Strategy (e.g., to Secure Storage)

1. Read: [docs/AUTHENTICATION.md](./docs/AUTHENTICATION.md#persistence)
2. Modify: `lib/services/auth_service.dart` - Change `_saveAuthState()`, `_clearAuthState()`, `_getAuthState()` methods
3. Update: `pubspec.yaml` - Add new storage package (e.g., `flutter_secure_storage`)
4. Test: Verify login persists across app restart

## For Developers: Code Review Checklist

When reviewing auth-related changes:

- [ ] Check if router is being recreated (should be created once)
- [ ] Verify redirect() reads current auth state, not stale value
- [ ] Ensure AuthRefreshNotifier is notified on auth changes
- [ ] Check splash screen doesn't use router's redirect()
- [ ] Verify _hasNavigated flag prevents multiple navigations
- [ ] Test persistence by restarting app
- [ ] Check for infinite redirect loops
- [ ] Verify test credentials (admin/password) still work
- [ ] Ensure all auth changes trigger route re-evaluation

## Related Documentation

- **Riverpod Docs:** https://riverpod.dev
- **GoRouter Docs:** https://pub.dev/packages/go_router
- **Flutter State Management:** https://flutter.dev/docs/development/data-and-backend/state-mgmt/intro
- **SharedPreferences:** https://pub.dev/packages/shared_preferences

## Contributing

When adding new features that interact with auth:

1. **Update relevant documentation** - Add to docs/ if it's a new concept
2. **Add debug logging** - Use `print()` statements with `DEBUG [Component]` prefix
3. **Write tests** - Add tests to test/ directory
4. **Follow SOLID** - Extract concerns into separate files (config/, providers/, services/, screens/)
5. **Update this file** - Add navigation entries if needed

## Troubleshooting

### Common Issues

**Splash screen never navigates:** 
→ Read [docs/SPLASH_SCREEN.md - Debugging](./docs/SPLASH_SCREEN.md#debugging-tips)

**Login doesn't redirect to dashboard:**
→ Read [docs/AUTHENTICATION.md - Debugging](./docs/AUTHENTICATION.md#debugging-tips)

**Auth doesn't persist across restart:**
→ Read [docs/AUTHENTICATION.md - Persistence](./docs/AUTHENTICATION.md#persistence)

**Infinite redirect loop:**
→ Check [docs/AUTHENTICATION.md - Key Design Decisions](./docs/AUTHENTICATION.md#key-design-decisions)

## Quick Links

- [Authentication Flow](./docs/AUTHENTICATION.md)
- [Splash Screen Details](./docs/SPLASH_SCREEN.md)
- [Source: Auth Provider](./lib/providers/auth_provider.dart)
- [Source: Auth Service](./lib/services/auth_service.dart)
- [Source: App Router](./lib/config/app_router.dart)
- [Source: Splash Screen](./lib/screens/splash_screen.dart)

---

**Last Updated:** May 18, 2026

For questions or clarifications, refer to the specific documentation files or examine the source code directly.
