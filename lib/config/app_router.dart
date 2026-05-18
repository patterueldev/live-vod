import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/dashboard.dart';
import '../screens/livetv_screen.dart';
import '../screens/videochat_screen.dart';
import '../providers/auth_provider.dart';
import '../services/logger_service.dart';

/// Listenable that notifies GoRouter when auth state changes
class AuthRefreshNotifier extends ChangeNotifier {
  void onAuthStateChanged() {
    notifyListeners();
  }
}

class AppRouter {
  static GoRouter buildRouter(GlobalKey<NavigatorState> navigatorKey, AuthRefreshNotifier refreshNotifier) {
    return GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: '/',
      refreshListenable: refreshNotifier,
      redirect: (context, state) {
        // Read current auth state dynamically from Riverpod
        final container = ProviderScope.containerOf(context, listen: false);
        final isAuth = container.read(authNotifierProvider);
        final isSplash = state.location == '/';
        
        log.d('[Router] Redirect: location=${state.location}, isAuth=$isAuth');
        
        // Allow splash to handle auth navigation
        if (isSplash) {
          return null;
        }
        
        // Redirect unauthenticated users away from protected routes
        if (!isAuth && state.location == '/dashboard') {
          log.i('[Router] Redirecting to /login (unauthenticated)');
          return '/login';
        }
        
        // Redirect authenticated users away from auth screens
        if (isAuth && (state.location == '/login' || state.location == '/register')) {
          log.i('[Router] Redirecting to /dashboard (already authenticated)');
          return '/dashboard';
        }
        
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/livetv',
          builder: (context, state) {
            final channelName = state.queryParameters['channel'] ?? 'Live Channel';
            final liveUrl = state.queryParameters['url'] ?? '';
            return LiveTVScreen(
              channelName: channelName,
              liveUrl: liveUrl,
            );
          },
        ),
        GoRoute(
          path: '/video-chat',
          builder: (context, state) {
            final roomId = state.queryParameters['roomId'];
            final peerId = state.queryParameters['peerId']; // Legacy support
            final peerName = state.queryParameters['peerName'];
            final serverUrl = state.queryParameters['serverUrl'];
            return VideoChatScreen(
              roomId: roomId,
              peerId: peerId, // Falls back if roomId not provided
              peerName: peerName,
              serverUrl: serverUrl,
            );
          },
        ),
      ],
    );
  }
}
