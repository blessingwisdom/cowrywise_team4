import 'package:cowrywise_team4/features/auth/auth_providers.dart';
import 'package:cowrywise_team4/features/auth/login_page.dart';
import 'package:cowrywise_team4/features/auth/splash_page.dart';
import 'package:cowrywise_team4/features/partner/invite_page.dart';
import 'package:cowrywise_team4/features/partner/privacy_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cowrywise_team4/app/app_shell.dart';
import 'package:cowrywise_team4/features/check_in/weekly_checkin_page.dart';
import 'package:cowrywise_team4/features/goal/goal_setup_page.dart';
import 'package:cowrywise_team4/features/partner/partner_page.dart';
import 'package:cowrywise_team4/features/today/today_page.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const goal = '/goal';
  static const today = '/today';
  static const checkIn = '/check-in';
  static const partner = '/partner';
  static const partnerInvite = '/partner/invite';
  static const partnerPrivacy = '/partner/privacy';
}

String? _authRedirect(AsyncValue<Object?> auth, String location) {
  if (!auth.hasValue && !auth.hasError) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }
  final signedIn = auth.value != null;
  if (!signedIn) return location == AppRoutes.login ? null : AppRoutes.login;
  if (location == AppRoutes.login || location == AppRoutes.splash) {
    return AppRoutes.today;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final authChanges = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => authChanges.value++);
  ref.onDispose(authChanges.dispose);
  final router = GoRouter(
    initialLocation: AppRoutes.today,
    refreshListenable: authChanges,
    redirect: (context, state) =>
        _authRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.goal,
                builder: (context, state) => const GoalSetupPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (context, state) => const TodayPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.checkIn,
                builder: (context, state) => const WeeklyCheckInPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.partner,
                builder: (context, state) => const PartnerPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.partner,
                builder: (context, state) => const PartnerPage(),
                routes: [
                  GoRoute(
                    path: 'invite',
                    builder: (context, state) => const InvitePage(),
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (context, state) => const PrivacyPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
