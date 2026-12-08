import 'package:go_router/go_router.dart';
import '../core/common/app_state.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/tools/tools_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/paywall/paywall_screen.dart';
import '../shared/main_shell.dart';

GoRouter buildRouter(AppState appState) => GoRouter(
      initialLocation: '/',
      redirect: (context, state) {
        final done = appState.onboardingDone;
        final onOnboarding = state.matchedLocation == '/onboarding';
        if (!done && !onOnboarding) return '/onboarding';
        if (done && onOnboarding) return '/';
        return null;
      },
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (ctx, _) => const OnboardingScreen(),
        ),
        ShellRoute(
          builder: (ctx, state, child) => MainShell(child: child),
          routes: [
            GoRoute(
              path: '/',
              builder: (ctx, _) => const HomeScreen(),
            ),
            GoRoute(
              path: '/tools',
              builder: (ctx, _) => const ToolsScreen(),
            ),
            GoRoute(
              path: '/settings',
              builder: (ctx, _) => const SettingsScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/paywall',
          builder: (ctx, _) => const PaywallScreen(),
        ),
      ],
      refreshListenable: appState,
    );
