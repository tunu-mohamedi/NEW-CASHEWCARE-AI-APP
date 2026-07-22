import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

import '../features/admin/screens/admin_screen.dart';
import '../features/analytics/screens/analytics_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/welcome_screen.dart';
import '../features/chat/screens/chat_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/help/screens/help_screen.dart';
import '../features/history/screens/history_screen.dart';
import '../features/leaf_ai/screens/analyzer_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/profile/screens/profile_hub_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/profile/screens/settings_screen.dart';
import '../features/specialist/screens/specialist_screen.dart';

// Router is created once and NEVER recreated on profile updates.
// refreshListenable triggers re-evaluation of redirect when auth or role changes.
final routerProvider = Provider<GoRouter>((ref) {
  // Use synchronous currentUser — populated from device cache instantly, no network needed.
  // Fall back to Hive-stored UID for offline sessions where Firebase hasn't restored yet.
  final hasCachedSession = FirebaseAuth.instance.currentUser != null ||
      (Hive.box<String>('prefs').get('last_uid') ?? '').isNotEmpty;
  final initialLocation = hasCachedSession ? '/dashboard' : '/';

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: _GoRouterRefreshStream(ref),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final prefs = Hive.box<String>('prefs');

      // Auth is still resolving cached session — hold position, do not redirect.
      if (authState is AsyncLoading) return null;

      final firebaseLoggedIn = authState.valueOrNull != null;
      // Offline fallback: trust the Hive-stored UID from last successful login.
      final offlineUid = prefs.get('last_uid') ?? '';
      final isLoggedIn = firebaseLoggedIn || offlineUid.isNotEmpty;

      final userRole = ref.read(userRoleStreamProvider).valueOrNull ?? '';
      final loc = state.matchedLocation;

      // Show onboarding on first run.
      final onboardingDone = prefs.get('onboarding_done') == 'true';
      if (!onboardingDone && loc != '/onboarding') return '/onboarding';

      final isAuthRoute = loc == '/' || loc == '/login' || loc == '/register';

      if (!isLoggedIn && !isAuthRoute && loc != '/onboarding') return '/';
      if (isLoggedIn && isAuthRoute) return '/dashboard';
      if (loc == '/admin' && userRole != 'admin') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/analyzer', builder: (_, __) => const AnalyzerScreen()),
      GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
      GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileHubScreen()),
      GoRoute(path: '/profile/edit', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/profile/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/help', builder: (_, __) => const HelpScreen()),
      GoRoute(path: '/analytics', builder: (_, __) => const AnalyticsScreen()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
      GoRoute(path: '/specialist', builder: (_, __) => const SpecialistScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _GoRouterRefreshStream extends ChangeNotifier {
  _GoRouterRefreshStream(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(userRoleStreamProvider, (_, __) => notifyListeners());
  }
}
