import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'config/app_router.dart';
import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'services/logger_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: MainApp()));
}

/// SRP: Navigator key holder
class AppNavigator {
  static final navigatorKey = GlobalKey<NavigatorState>();
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Create notifier that triggers router refresh on auth state change
    final authRefreshNotifier = AuthRefreshNotifier();
    
    // Watch auth state changes and notify router
    ref.listen(authNotifierProvider, (previous, next) {
      log.d('[Main] Auth state changed from $previous to $next, notifying router');
      authRefreshNotifier.onAuthStateChanged();
    });
    
    // Create router with the refresh notifier
    final navigatorKey = AppNavigator.navigatorKey;
    final router = AppRouter.buildRouter(navigatorKey, authRefreshNotifier);
    
    return MaterialApp.router(
      routerConfig: router,
      title: 'THE Free TV',
      theme: AppTheme.buildTheme(),
    );
  }
}