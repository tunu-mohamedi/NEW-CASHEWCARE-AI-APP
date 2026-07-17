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
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: _GoRouterRefreshStream(ref),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);

      // Auth is still resolving cached session — hold position, do not redirect.
      // _GoRouterRefreshStream will fire once the stream emits.
      if (authState is AsyncLoading) return null;

      final isLoggedIn = authState.valueOrNull != null;
      final userRole = ref.read(userRoleStreamProvider).valueOrNull ?? '';
      final loc = state.matchedLocation;

      // Show onboarding on first run (Hive box is always open by this point).
      final onboardingDone =
          Hive.box<String>('prefs').get('onboarding_done') == 'true';
      if (!onboardingDone && loc != '/onboarding') return '/onboarding';

      final isAuthRoute =
          loc == '/' || loc == '/login' || loc == '/register';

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
    // Notify router when auth state changes (login / logout)
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    // Notify router when the user's role changes (e.g. Firestore console update)
    ref.listen(userRoleStreamProvider, (_, __) => notifyListeners());
  }
}
