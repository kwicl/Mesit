import 'day.dart';
import 'habit_history.dart';

/// Moments sonores de l'app. Le nom est aussi celui du fichier son.
enum FeedbackKind { validate, increment, undo, goal, record, timer }

/// Retour à donner quand une saisie fait passer de [before] à [after].
FeedbackKind feedbackFor(
  HabitHistory before,
  HabitHistory after,
  Day day,
  Day today,
) {
  final was = before.entryOn(day).value;
  final value = after.entryOn(day).value;
  if (value < was) return FeedbackKind.undo;
  if (after.isDone(day) && !before.isDone(day)) {
    final best = before.streak(today).best;
    final streak = after.streak(today);
    return best > 0 && streak.best > best && streak.current == streak.best
        ? FeedbackKind.record
        : FeedbackKind.validate;
  }
  return FeedbackKind.increment;
}
