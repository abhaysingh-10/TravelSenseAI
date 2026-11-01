import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/trip_provider.dart';
import '../../providers/expense_provider.dart';
import '../../models/user_model.dart';
import '../main_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800), // Speed of fade in/out
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _playAnimationAndNavigate();
  }

  Future<void> _playAnimationAndNavigate() async {
    // 1. Start the visual entrance animation
    final animationFuture = _controller.forward();

    // 2. Perform the persistent auth / session check concurrently
    final sessionCheckFuture = ref.read(authProvider.notifier).checkSession();

    // 3. Keep splash visible for a minimum duration to avoid flickering
    final minDelayFuture = Future.delayed(const Duration(milliseconds: 900));

    // Wait for all to complete
    final results = await Future.wait([
      animationFuture,
      minDelayFuture,
      sessionCheckFuture,
    ]);

    if (!mounted) return;

    final AuthStatus authStatus = results[2] as AuthStatus;

    if (authStatus == AuthStatus.authenticated) {
      // Pre-fetch trips and expenses while still on splash screen so Home screen loads instantly
      await Future.wait([
        ref.read(tripListProvider.notifier).fetchTrips(),
        ref.read(expenseListProvider.notifier).fetchExpenses(),
      ]).timeout(const Duration(milliseconds: 1200), onTimeout: () => []);
    }

    if (!mounted) return;

    Widget destination;
    switch (authStatus) {
      case AuthStatus.authenticated:
        destination = const MainScreen();
        break;
      case AuthStatus.firstTime:
        destination = const OnboardingScreen();
        break;
      case AuthStatus.unauthenticated:
      default:
        destination = const LoginScreen();
        break;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).primaryColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: const Icon(
            Icons.location_on,
            size: 100,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
