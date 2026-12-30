import 'day.dart';
import 'habit_history.dart';

/// Avancement d'une journée, de 0 à 1. Null si rien ne compte ce jour-là.
double? dayProgress(Iterable<HabitHistory> histories, Day day) {
  final counted = histories.where((h) => h.countsOn(day)).toList();
  if (counted.isEmpty) return null;
  return counted.fold(0.0, (sum, h) => sum + h.progressOn(day)) /
      counted.length;
}

/// Score global sur 100 : part atteinte / part attendue sur 7 jours.
///
/// Les repos sont ignorés. La journée en cours ne compte que pour les
/// habitudes déjà atteintes. Null s'il n'y a encore rien à mesurer.
int? globalScore(Iterable<HabitHistory> histories, Day today, {Day? end}) {
  var achieved = 0.0;
  var expected = 0.0;
  for (final history in histories) {
    final share = history.weekShare(end ?? today, today);
    achieved += share.achieved;
    expected += share.expected;
  }
  return expected == 0 ? null : (100 * achieved / expected).round();
}
