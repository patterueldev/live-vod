# Splash Screen

This document describes the SplashScreen component, its animation, and role in the authentication initialization flow.

## Overview

The SplashScreen is the **first screen shown to the user** when the app launches. Its primary responsibility is to:

1. Display branding ("THE Free TV") with fade-in animation
2. Show a loading indicator while checking authentication status
3. Navigate to the appropriate screen (/login or /dashboard) based on auth result

## Component Structure

**File:** `lib/screens/splash_screen.dart`

```dart
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _hasNavigated = false;  // Prevent multiple navigations
}
```

**Key Features:**
- `ConsumerStatefulWidget` for access to Riverpod providers
- `SingleTickerProviderStateMixin` for animation
- `_hasNavigated` flag to prevent duplicate navigation attempts

## Animation

### Fade-In Effect

The splash screen title fades in over 800ms with an ease-in curve.

```dart
@override
void initState() {
  super.initState();
  
  _animationController = AnimationController(
    duration: const Duration(milliseconds: 800),
    vsync: this,
  );
  
  _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
    CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
  );
  
  _animationController.forward();
}
```

**Animation Details:**
- **Duration:** 800ms
- **Curve:** `Curves.easeIn` (starts slow, speeds up)
- **Value Range:** 0.0 → 1.0 (fully transparent → fully opaque)
- **UI Element:** "THE Free TV" text

### Layout

```dart
return Scaffold(
  body: Center(
    child: FadeTransition(
      opacity: _fadeAnimation,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'THE Free TV',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.blueAccent,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 24),
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
          ),
        ],
      ),
    ),
  ),
);
```

**Visual Elements:**
- **Title:** "THE Free TV" (40pt bold, blue accent, 2pt letter spacing)
- **Separator:** 24pt vertical space
- **Loading:** Spinning CircularProgressIndicator (blue accent)
- **Layout:** Centered column on full-screen scaffold
- **Background:** Dark theme (black from AppTheme)

## Authentication Check Flow

### Step 1: Listener Setup

In the `build()` method, the splash screen sets up a listener for auth initialization:

```dart
@override
Widget build(BuildContext context) {
  ref.listen(authInitializedProvider, (previous, next) {
    // Listener called when authInitializedProvider changes state
  });
  // ... return UI
}
```

**Why in build():** `ref.listen()` requires being called during build.

### Step 2: State Transition Detection

The listener only processes when transitioning from loading → data state:

```dart
ref.listen(authInitializedProvider, (previous, next) {
  if (_hasNavigated) return;  // Prevent multiple navigations
  
  // Check for loading → data transition
  final wasLoading = previous?.isLoading ?? true;
  final isNowData = next.hasValue;
  
  if (wasLoading && isNowData) {
    _hasNavigated = true;
    // Proceed to navigation logic
  }
});
```

**Purpose:**
- Prevents listener from firing on every build
- Ensures we only navigate once when auth check completes
- `previous?.isLoading` returns `true` for first check (null case)

### Step 3: Read Auth Result

Once auth check completes, read the current authentication state:

```dart
if (wasLoading && isNowData) {
  _hasNavigated = true;
  
  final isAuth = ref.read(authNotifierProvider);  // true or false
  final targetRoute = isAuth ? '/dashboard' : '/login';
  
  print('DEBUG [Splash] Auth completed. isAuth=$isAuth, targetRoute=$targetRoute');
}
```

**Reading Strategy:**
- `ref.read()` gets current value without watching (we don't need reactivity)
- `authNotifierProvider` holds the boolean auth state
- `true` = authenticated → navigate to dashboard
- `false` = not authenticated → navigate to login

### Step 4: Schedule Navigation

Navigation is deferred to the next frame using `addPostFrameCallback`:

```dart
SchedulerBinding.instance.addPostFrameCallback((_) {
  if (mounted) {
    print('DEBUG [Splash] Navigating to $targetRoute');
    context.go(targetRoute);
  }
});
```

**Why deferred:**
- Ensures current frame finishes building before navigation
- Prevents "setState during build" warnings
- `mounted` check ensures widget still exists (not disposed)

### Step 5: Handle Errors

If auth check fails, navigate to login with error handling:

```dart
if (next.hasError) {
  _hasNavigated = true;
  print('DEBUG [Splash] Auth error: ${next.error}, navigating to /login');
  SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted) context.go('/login');
  });
}
```

## Complete Flow Diagram

```mermaid
stateDiagram-v2
    [*] --> SplashBuild: Widget builds
    SplashBuild --> InitState: initState() called
    InitState --> StartAnimation: Start 800ms fade animation
    StartAnimation --> BuildMethod: build() method
    BuildMethod --> SetupListener: Setup listener on<br/>authInitializedProvider
    SetupListener --> ProviderCalling: FutureProvider calls<br/>auth.initialize()
    
    ProviderCalling --> CheckAuth: Call authService<br/>.isAuthenticated()
    CheckAuth --> QueryPrefs: Check SharedPreferences<br/>for username
    QueryPrefs --> SimDelay: Wait 1-3 seconds<br/>(simulated)
    SimDelay --> TransitionState: State transitions<br/>AsyncLoading → AsyncValue
    
    TransitionState --> DetectTransition: Listener detects<br/>loading→data transition
    DetectTransition --> ReadAuth: Read authNotifierProvider<br/>(true or false)
    ReadAuth --> DetermineRoute: Determine target route<br/>(/dashboard or /login)
    DetermineRoute --> ScheduleNav: Schedule navigation via<br/>addPostFrameCallback()
    ScheduleNav --> Navigate: context.go(targetRoute)
    Navigate --> RouterProcess: GoRouter processes<br/>navigation request
    RouterProcess --> Dispose: SplashScreen disposed
    Dispose --> ShowScreen: New screen shown
    ShowScreen --> [*]
```

## Timing

Visualize the complete user experience timeline from app launch to navigation:

### User Experience Timeline

```mermaid
timeline
    title Splash Screen Timeline
    section App Startup
        0ms: App launches
        0-800ms: Splash screen shows
        0-800ms: Text fades in
    section Auth Check
        800ms: Ready for auth check
        1000ms: Auth check starts (1-3s simulated delay)
        2000-3000ms: Auth service processing
    section Navigation
        3000ms: Auth check completes
        3010ms: Navigation triggered
        3020ms: New screen (dashboard or login) appears
    
    Total Duration: ~3.5 seconds from launch to final screen
```

### Animation Timing

```mermaid
timeline
    title Animation vs Auth Check Timeline
    section Animation Phase
        0ms: animationController.forward() called
        0-800ms: Text opacity: 0.0 → 1.0
        800ms: Animation complete (fully opaque)
    section Waiting Phase
        800-3000ms: Waiting for auth check
        Text remains visible
        Loading spinner continues
    section Auth Phase
        3000ms: Auth check completes
        3000ms: Navigation happens
        Animation already done
```

The animation completes before the auth check, so the user sees the fully visible "THE Free TV" title while the loading spinner continues.

## Key Design Decisions

### 1. **No Redirect in Router**

The splash screen doesn't use GoRouter's `redirect()` function. Instead, it manually navigates using `context.go()`.

**Why:**
- Prevents redirect loops (if both splash and router try to navigate)
- Gives splash full control of initial auth check
- Splash can display for animation before navigating

### 2. **Manual State Transition Check**

The listener uses `wasLoading && isNowData` to detect transitions instead of always running on changes.

```dart
// ✅ Only runs when transitioning from loading to data
if (wasLoading && isNowData) { navigate(); }

// ❌ Runs on every state change
next.when(
  data: (_) { navigate(); }  // Fires multiple times!
);
```

### 3. **_hasNavigated Flag**

A single boolean flag prevents navigation attempts after the first successful one.

```dart
if (_hasNavigated) return;
// ...
_hasNavigated = true;
// Navigate
```

**Prevents:**
- Multiple navigation attempts if listener fires again
- Navigation race conditions
- Stack overflow from repeated navigation calls

### 4. **addPostFrameCallback Timing**

Navigation is scheduled for the next frame to avoid flutter build warnings.

```dart
// ❌ Immediate navigation during build
context.go(targetRoute);

// ✅ Navigation after frame finishes
SchedulerBinding.instance.addPostFrameCallback((_) {
  context.go(targetRoute);
});
```

## Testing

### Manual Test Cases

#### Test 1: Fresh Install
```
1. Clear app data or fresh install
2. Run: flutter run
3. Expected:
   - Splash shows for 1-3 seconds
   - Text fades in smoothly
   - Loading spinner visible
   - Auto-redirects to /login
   - ✅ PASS
```

#### Test 2: Logged-In Session
```
1. Login (admin/password)
2. Quit app (Cmd+C)
3. Run app again
4. Expected:
   - Splash shows with animation
   - Auto-redirects to /dashboard (no login needed)
   - ✅ PASS
```

#### Test 3: Animation Visibility
```
1. Run: flutter run
2. Observe splash screen
3. Expected:
   - "THE Free TV" text fades in
   - Text becomes fully visible before navigation
   - Loading spinner spins
   - ✅ PASS
```

#### Test 4: Logs and Debugging
```
1. Run: flutter run
2. Check console output
3. Expected:
   - "DEBUG [Splash] Auth completed. isAuth=..."
   - "DEBUG [Splash] Navigating to /login or /dashboard"
   - ✅ PASS
```

### Widget Tests

Example test for splash screen:

```dart
testWidgets('SplashScreen shows loading indicator', (tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(
        routerConfig: AppRouter.buildRouter(navigatorKey, refreshNotifier),
      ),
    ),
  );
  
  expect(find.byType(CircularProgressIndicator), findsOneWidget);
  expect(find.text('THE Free TV'), findsOneWidget);
});

testWidgets('SplashScreen navigates after auth', (tester) async {
  // ... setup with auth provider mocked
  await tester.pumpWidget(...);
  await tester.pumpAndSettle();  // Wait for animation and navigation
  
  expect(find.byType(LoginScreen), findsOneWidget);
});
```

## Debugging Tips

### Issue: Splash Never Navigates

**Symptom:** App stuck on splash screen forever

**Possible Causes:**
1. `authInitializedProvider` never completes
2. Listener not being called
3. `_hasNavigated` stuck as true

**Debug Steps:**
```bash
# Check console for auth debug logs
# Look for: "DEBUG [Splash] Auth completed."

# If not appearing:
# 1. Check auth service has 1-3 second delay
# 2. Check SharedPreferences is working
# 3. Add print statements in listener
```

### Issue: Multiple Navigations

**Symptom:** App rapidly cycles between screens

**Possible Causes:**
1. `_hasNavigated` flag not working
2. Listener firing multiple times
3. Router's redirect logic also navigating

**Solution:**
- Verify `_hasNavigated = true` is set before navigation
- Check that listener only has one `if (wasLoading && isNowData)` block
- Ensure router's redirect doesn't handle splash route

### Issue: Animation Janky or Slow

**Symptom:** Text fade-in is stuttering or not smooth

**Possible Causes:**
1. Device performance
2. High-cost auth check running on main thread
3. Curve not suitable

**Solution:**
```dart
// Adjust animation duration
duration: const Duration(milliseconds: 600),  // Shorter duration

// Or change curve
curve: Curves.easeInOut,  // Different curve
```

### Enable Verbose Logging

Add print statements to trace exact execution:

```dart
ref.listen(authInitializedProvider, (previous, next) {
  print('SPLASH: previous=$previous, next=$next');
  print('SPLASH: wasLoading=${previous?.isLoading}, isNowData=${next.hasValue}');
  
  if (_hasNavigated) {
    print('SPLASH: Already navigated, returning early');
    return;
  }
  // ...
});
```

## Related Files

- [lib/screens/splash_screen.dart](../lib/screens/splash_screen.dart) - Implementation
- [lib/providers/auth_provider.dart](../lib/providers/auth_provider.dart) - Auth state providers
- [lib/services/auth_service.dart](../lib/services/auth_service.dart) - Auth service with delay
- [docs/AUTHENTICATION.md](./AUTHENTICATION.md) - Full auth flow documentation
