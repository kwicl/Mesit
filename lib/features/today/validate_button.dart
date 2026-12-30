import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit.dart';
import '../../domain/habit_history.dart';
import 'validate_habit.dart';

/// Bouton carré : coche ou +1, plein une fois l'habitude atteinte.
class ValidateButton extends ConsumerWidget {
  const ValidateButton({required this.history, required this.day, super.key});

  final HabitHistory history;
  final Day day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = history.isDone(day);
    final counter = history.habit.type == TrackingType.counter;
    return IconButton(
      tooltip: '${actionLabel(history, day)} : ${history.habit.name}',
      onPressed: () => validateHabit(context, ref, history, day),
      icon: Icon(counter ? Icons.add_rounded : Icons.check_rounded),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        backgroundColor: done ? AppColors.green : AppColors.surface,
        foregroundColor: done ? AppColors.onGreen : AppColors.green,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
    );
  }
}
