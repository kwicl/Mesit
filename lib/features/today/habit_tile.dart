import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/panel.dart';
import '../../shared/progress_bar.dart';
import 'validate_button.dart';

/// Tuile photo : le texte est sur une plaque blanche, lisible quelle que soit
/// la photo.
class HabitTile extends StatelessWidget {
  const HabitTile({
    required this.history,
    required this.day,
    required this.today,
    super.key,
  });

  final HabitHistory history;
  final Day day;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final streak = history.streak(today);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: Stack(
        children: [
          Positioned.fill(child: HabitPhoto(habit: history.habit)),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => context.push(Routes.habit(history.habit.id)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: ValidateButton(history: history, day: day),
                ),
                const SizedBox(height: 44),
                Panel(
                  onTap: () => context.push(Routes.habit(history.habit.id)),
                  radius: AppRadius.plate,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        history.habit.name,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(entryLabel(history, day), style: text.bodySmall),
                      if (streak.current > 0)
                        Text(
                          'Série : ${streakLabel(streak)}',
                          style: text.bodySmall!.copyWith(
                            color: AppColors.green,
                          ),
                        ),
                      const SizedBox(height: 8),
                      ProgressBar(
                        progress: history.progressOn(day),
                        color: Color(history.habit.accentColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
