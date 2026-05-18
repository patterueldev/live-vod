import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/auth_provider.dart';
import '../services/logger_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    // Setup fade-in animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    // Start animation
    _animationController.forward();

    // Ask for video-call permissions early so users can grant once at startup.
    _requestStartupPermissions();
  }

  Future<void> _requestStartupPermissions() async {
    try {
      final cameraStatus = await Permission.camera.status;
      final micStatus = await Permission.microphone.status;

      if (!cameraStatus.isGranted) {
        await Permission.camera.request();
      }
      if (!micStatus.isGranted) {
        await Permission.microphone.request();
      }

      log.d('[Splash] Startup permission check completed');
    } catch (e) {
      log.w('[Splash] Startup permission request failed: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use ref.listen in build() to watch for auth completion
    ref.listen(authInitializedProvider, (previous, next) {
      // Only navigate once when transitioning from loading to data
      if (_hasNavigated) return;

      // Check if we're transitioning from loading to data state
      final wasLoading = previous?.isLoading ?? true;
      final isNowData = next.hasValue;

      if (wasLoading && isNowData) {
        _hasNavigated = true;
        final isAuth = ref.read(authNotifierProvider);
        final targetRoute = isAuth ? '/dashboard' : '/login';
        log.d(
            '[Splash] Auth completed. isAuth=$isAuth, targetRoute=$targetRoute');

        // Navigate after this frame
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            log.i('[Splash] Navigating to $targetRoute');
            context.go(targetRoute);
          }
        });
      } else if (next.hasError) {
        _hasNavigated = true;
        log.e('[Splash] Auth error: ${next.error}, navigating to /login');
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/login');
        });
      }
    });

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
  }
}
