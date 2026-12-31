import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/budget/budget_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../domain/debt.dart';
import '../features/debts/debt_details_screen.dart';
import '../features/debts/debt_form_screen.dart';
import '../features/debts/debts_screen.dart';
import '../features/goals/goal_details_screen.dart';
import '../features/goals/goal_form_screen.dart';
import '../features/goals/goals_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/splash/splash_screen.dart';
import '../features/transactions/transaction_details_screen.dart';
import '../features/transactions/transaction_form_screen.dart';
import '../features/transactions/transaction_history_screen.dart';

abstract final class Routes {
  static const splash = '/';
  static const setup = '/setup';
  static const home = '/home';
  static const reports = '/reports';
  static const budget = '/budget';
  static const profile = '/profile';
  static const add = '/add';
  static const debts = '/debts';
  static String newDebt(DebtKind k) => '/debts/new/${k.name}';
  static String debt(String id) => '/debts/$id';
  static String editDebt(String id) => '/debts/$id/edit';
  static const goals = '/goals';
  static const newGoal = '/goals/new';
  static String goal(String id) => '/goals/$id';
  static String editGoal(String id) => '/goals/$id/edit';
  static const transactions = '/transactions';
  static String transaction(String id) => '/transactions/$id';
  static String editTransaction(String id) => '/transactions/$id/edit';
}

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: root,
    initialLocation: Routes.splash,
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Routes.setup,
        pageBuilder: (_, s) => _fade(s, const SetupScreen()),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, s, shell) => _fade(s, AppShell(shell: shell)),
        branches: [
          for (final (path, screen) in const [
            (Routes.home, DashboardScreen()),
            (Routes.reports, ReportsScreen()),
            (Routes.budget, BudgetScreen()),
            (Routes.profile, ProfileScreen()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (_, _) => screen)],
            ),
        ],
      ),
      GoRoute(
        path: Routes.add,
        parentNavigatorKey: root,
        pageBuilder: (_, s) => MaterialPage(
          key: s.pageKey,
          fullscreenDialog: true,
          child: const TransactionFormScreen(),
        ),
      ),
      GoRoute(
        path: Routes.debts,
        parentNavigatorKey: root,
        builder: (_, _) => const DebtsScreen(),
        routes: [
          GoRoute(
            path: 'new/:kind',
            parentNavigatorKey: root,
            builder: (_, s) => DebtFormScreen(
              kind: s.pathParameters['kind'] == DebtKind.borrowed.name
                  ? DebtKind.borrowed
                  : DebtKind.lent,
            ),
          ),
          GoRoute(
            path: ':id',
            parentNavigatorKey: root,
            builder: (_, s) => DebtDetailsScreen(id: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                parentNavigatorKey: root,
                builder: (_, s) =>
                    DebtFormScreen(editId: s.pathParameters['id']),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.goals,
        parentNavigatorKey: root,
        builder: (_, _) => const GoalsScreen(),
        routes: [
          GoRoute(
            path: 'new',
            parentNavigatorKey: root,
            builder: (_, _) => const GoalFormScreen(),
          ),
          GoRoute(
            path: ':id',
            parentNavigatorKey: root,
            builder: (_, s) => GoalDetailsScreen(id: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                parentNavigatorKey: root,
                builder: (_, s) =>
                    GoalFormScreen(editId: s.pathParameters['id']),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.transactions,
        parentNavigatorKey: root,
        builder: (_, _) => const TransactionHistoryScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: root,
            builder: (_, s) =>
                TransactionDetailsScreen(id: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                parentNavigatorKey: root,
                builder: (_, s) =>
                    TransactionFormScreen(editId: s.pathParameters['id']),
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

Page<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage(
  key: s.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 350),
  transitionsBuilder: (_, a, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: child,
  ),
);
