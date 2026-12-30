import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme.dart';
import '../../app/timer_controller.dart';
import '../../domain/day.dart';
import '../../domain/habit.dart';
import '../../domain/habit_history.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/panel.dart';
import '../../shared/progress_bar.dart';
import 'validate_habit.dart';

/// Prochaine habitude à faire. Null : la journée est complète.
class FeaturedHabit extends ConsumerWidget {
  const FeaturedHabit({
    required this.history,
    required this.day,
    required this.today,
    required this.photoHeight,
    super.key,
  });

  final HabitHistory? history;
  final Day day;
  final Day today;

  /// Hauteur de photo visible au-dessus de la plaque.
  final double photoHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final history = this.history;
    if (history == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.greenSoft,
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Journée complète', style: text.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Rien d’autre à faire pour ce jour.',
              style: text.bodyMedium!.copyWith(color: AppColors.text),
            ),
          ],
        ),
      );
    }
    final habit = history.habit;
    final streak = history.streak(today);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: Stack(
        children: [
          Positioned.fill(child: HabitPhoto(habit: habit)),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: () => context.push(Routes.habit(habit.id))),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(10, photoHeight, 10, 10),
            child: Panel(
              radius: AppRadius.plate,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'À faire maintenant',
                    style: text.labelSmall!.copyWith(color: AppColors.green),
                  ),
                  const SizedBox(height: 2),
                  Text(habit.name, style: text.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    [
                      entryLabel(history, day),
                      if (streak.current > 0) 'série de ${streakLabel(streak)}',
                    ].join(' · '),
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  ProgressBar(
                    progress: history.progressOn(day),
                    color: Color(habit.accentColor),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => validateHabit(context, ref, history, day),
                    icon: habit.type == TrackingType.counter
                        ? null
                        : const Icon(Icons.check_rounded, size: 20),
                    label: Text(actionLabel(history, day)),
                  ),
                  if (habit.type == TrackingType.duration) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final router = GoRouter.of(context);
                        await ref
                            .read(timerProvider.notifier)
                            .start(history, day);
                        await router.push(Routes.session(habit.id));
                      },
                      icon: const Icon(Icons.timer_outlined, size: 20),
                      label: const Text('Lancer le minuteur'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
