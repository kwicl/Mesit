import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/coming_soon_screen.dart';
import '../features/habits/habit_detail_screen.dart';
import '../features/habits/habit_editor_screen.dart';
import '../features/habits/manage_habits_screen.dart';
import '../features/session/session_screen.dart';
import '../features/settings/account_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/today/today_screen.dart';
import '../features/tracking/tracking_screen.dart';
import '../shared/page_scaffold.dart';
import 'providers.dart';
import 'shell.dart';

abstract final class Routes {
  static const today = '/';
  static const goals = '/objectifs';
  static const tracking = '/suivi';
  static const settings = '/reglages';
  static const manageHabits = '/reglages/habitudes';
  static const account = '/reglages/compte';
  static const newHabit = '/nouvelle-habitude';
  static String habit(String id) => '/habitude/$id';
  static String editHabit(String id) => '/habitude/$id/modifier';
  static String session(String id) => '/session/$id';
}

extension LeaveRoute on GoRouter {
  /// Ferme la page. Ouverte par son adresse ou rechargée dans un navigateur,
  /// elle n'a pas de page précédente : retour à Aujourd'hui.
  void leave() => canPop() ? pop() : go(Routes.today);
}

GoRouter buildRouter() => GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        _branch(Routes.today, const TodayScreen()),
        _branch(
          Routes.goals,
          const ComingSoonScreen(title: 'Objectifs', phase: 3),
        ),
        _branch(Routes.tracking, const TrackingScreen()),
        _branch(Routes.settings, const SettingsScreen()),
      ],
    ),
    GoRoute(
      path: Routes.manageHabits,
      builder: (_, _) => const ManageHabitsScreen(),
    ),
    GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
    GoRoute(
      path: Routes.newHabit,
      builder: (_, _) => const HabitEditorScreen(),
    ),
    GoRoute(
      path: '/habitude/:id',
      builder: (_, state) =>
          HabitDetailScreen(habitId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/habitude/:id/modifier',
      builder: (_, state) => Consumer(
        builder: (_, ref, _) {
          // Sans l'habitude chargée, l'éditeur en créerait une nouvelle.
          final id = state.pathParameters['id']!;
          return ref.watch(habitProvider(id)) == null
              ? const PageScaffold(title: 'Habitude', children: [])
              : HabitEditorScreen(habitId: id);
        },
      ),
    ),
    GoRoute(
      path: '/session/:id',
      builder: (_, state) =>
          SessionScreen(habitId: state.pathParameters['id']!),
    ),
  ],
);

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);
