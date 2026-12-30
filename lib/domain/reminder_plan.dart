import 'day.dart';
import 'habit_history.dart';

class PlannedReminder {
  const PlannedReminder({
    required this.habitId,
    required this.habitName,
    required this.at,
  });

  final String habitId;
  final String habitName;

  /// Heure locale.
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.habitId == habitId &&
      other.habitName == habitName &&
      other.at == at;

  @override
  int get hashCode => Object.hash(habitId, habitName, at);
}

/// Prochains rappels, du plus proche au plus lointain.
///
/// iOS garde 64 notifications en attente au plus, d'où [limit]. Un jour atteint
/// ou en repos ne sonne pas, ni un quota hebdomadaire déjà rempli.
List<PlannedReminder> planReminders(
  Iterable<HabitHistory> histories,
  DateTime now, {
  int days = 14,
  int limit = 60,
}) {
  final today = Day.of(now);
  final planned = <PlannedReminder>[];
  for (final history in histories) {
    final habit = history.habit;
    for (var i = 0; i < days; i++) {
      final day = today.addDays(i);
      final rule = habit.ruleOn(day);
      if (!history.isPlanned(day) ||
          history.isDone(day) ||
          history.entryOn(day).isRest ||
          (rule.isWeekly && history.doneInWeek(day) >= rule.timesPerWeek)) {
        continue;
      }
      for (final minute in habit.reminders) {
        final at = DateTime(day.year, day.month, day.day, 0, minute);
        if (at.isAfter(now)) {
          planned.add(
            PlannedReminder(habitId: habit.id, habitName: habit.name, at: at),
          );
        }
      }
    }
  }
  planned.sort((a, b) => a.at.compareTo(b.at));
  return planned.take(limit).toList();
}
