import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/day.dart';
import '../../domain/entry.dart';
import '../../domain/feedback_kind.dart';
import '../../domain/habit.dart';
import '../../domain/habit_history.dart';
import '../../shared/format.dart';

/// Libellé du bouton de validation.
String actionLabel(HabitHistory history, Day day) {
  final habit = history.habit;
  if (habit.type == TrackingType.counter) return '+${formatNumber(habit.step)}';
  return history.isDone(day) ? 'Annuler' : 'Valider';
}

/// Valide en un appui, puis propose d'annuler.
Future<void> validateHabit(
  BuildContext context,
  WidgetRef ref,
  HabitHistory history,
  Day day,
) async {
  final repository = ref.read(habitRepositoryProvider);
  final feedback = ref.read(feedbackServiceProvider);
  final habit = history.habit;
  final previous = history.entryOn(day);
  final counter = habit.type == TrackingType.counter;
  final undoing = !counter && history.isDone(day);
  final value = counter
      ? previous.value + habit.step
      : (undoing ? 0.0 : habit.ruleOn(day).target);
  final messenger = ScaffoldMessenger.of(context);

  await saveEntry(
    ref,
    history,
    day,
    DayEntry(value: value),
    () => repository.tap(history, day),
  );
  final message = switch (habit.type) {
    TrackingType.counter => '${habit.name} : +${formatNumber(habit.step)}',
    _ when undoing => '${habit.name} : remis à zéro',
    _ => '${habit.name} : validé',
  };
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis),
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: 'Rétablir',
          onPressed: () {
            feedback.play(FeedbackKind.undo);
            repository.undoTap(habit, day, previous);
          },
        ),
      ),
    );
}

/// Exécute [write], qui mène à [next], avec le son et l'animation associés.
Future<void> saveEntry(
  WidgetRef ref,
  HabitHistory history,
  Day day,
  DayEntry next,
  Future<void> Function() write,
) async {
  final feedback = ref.read(feedbackServiceProvider);
  final pulse = ref.read(pulseProvider.notifier);
  final kind = feedbackFor(
    history,
    history.withEntry(day, next),
    day,
    ref.read(todayProvider),
  );
  await write();
  if (kind != FeedbackKind.undo) pulse.pulse();
  // Sans attendre : le son ne retarde jamais la saisie.
  feedback.play(kind).ignore();
}
