import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cowrywise_team4/app/app_shell.dart';
import 'package:cowrywise_team4/features/check_in/weekly_checkin_page.dart';
import 'package:cowrywise_team4/features/goal/goal_setup_page.dart';
import 'package:cowrywise_team4/features/partner/partner_page.dart';
import 'package:cowrywise_team4/features/today/today_page.dart';

abstract final class AppRoutes {
  static const goal = '/goal';
  static const today = '/today';
  static const checkIn = '/check-in';
  static const partner = '/partner';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.today,
    routes: [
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
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
