import 'dart:math' as math;

import 'day.dart';
import 'entry.dart';
import 'habit.dart';

enum _Outcome { hit, miss, skip }

class Streak {
  const Streak({
    required this.current,
    required this.best,
    required this.inWeeks,
  });

  final int current;
  final int best;

  /// Une habitude « X fois par semaine » compte sa série en semaines.
  final bool inWeeks;
}

/// Une habitude et l'état de chacun de ses jours.
class HabitHistory {
  HabitHistory(this.habit, this.entries);

  final Habit habit;
  final Map<Day, DayEntry> entries;

  /// Copie où [day] vaut [entry].
  HabitHistory withEntry(Day day, DayEntry entry) =>
      HabitHistory(habit, {...entries, day: entry});

  DayEntry entryOn(Day day) => entries[day] ?? DayEntry.empty;
  double progressOn(Day day) => entryOn(day).progress(habit.ruleOn(day).target);
  bool isDone(Day day) => !entryOn(day).isRest && progressOn(day) >= 1;

  /// Premier jour suivi : une saisie antérieure à la création compte aussi.
  late final Day firstDay = entries.keys.fold(
    habit.startDay,
    (first, day) => day < first ? day : first,
  );

  /// Jour où l'habitude est proposée à l'utilisateur.
  bool isPlanned(Day day) => day >= firstDay && habit.ruleOn(day).includes(day);

  /// Jour qui compte dans le bilan quotidien.
  ///
  /// « X fois par semaine » n'impose aucun jour précis : le jour ne compte que
  /// si une saisie existe.
  bool countsOn(Day day) =>
      isPlanned(day) &&
      !entryOn(day).isRest &&
      (!habit.ruleOn(day).isWeekly || progressOn(day) > 0);

  int doneInWeek(Day day) =>
      Iterable.generate(7, day.monday.addDays).where(isDone).length;

  Streak streak(Day today) {
    final weekly = habit.ruleOn(today).isWeekly;
    // Passer de jours à semaines change l'unité : la série repart de là.
    var start = firstDay;
    for (final rule in habit.rules) {
      if (rule.fromDay <= today && rule.isWeekly != weekly) {
        final next = habit.rules.where((r) => r.fromDay > rule.fromDay);
        if (next.isNotEmpty) start = next.first.fromDay;
      }
    }
    final outcomes = weekly
        ? _weekOutcomes(start, today)
        : _dayOutcomes(start, today);
    var run = 0;
    var best = 0;
    for (final outcome in outcomes) {
      switch (outcome) {
        case _Outcome.hit:
          best = math.max(best, ++run);
        case _Outcome.miss:
          run = 0;
        case _Outcome.skip:
          break;
      }
    }
    return Streak(current: run, best: best, inWeeks: weekly);
  }

  Iterable<_Outcome> _dayOutcomes(Day start, Day today) sync* {
    for (var day = start; day <= today; day = day.addDays(1)) {
      if (!isPlanned(day) || entryOn(day).isRest) {
        yield _Outcome.skip;
      } else if (isDone(day)) {
        yield _Outcome.hit;
      } else {
        // La journée en cours n'est pas encore perdue.
        yield day == today ? _Outcome.skip : _Outcome.miss;
      }
    }
  }

  Iterable<_Outcome> _weekOutcomes(Day start, Day today) sync* {
    for (
      var monday = start.monday;
      monday <= today;
      monday = monday.addDays(7)
    ) {
      final days = List.generate(7, monday.addDays);
      final sunday = days.last;
      final available = days
          .where((d) => d >= start && !entryOn(d).isRest)
          .length;
      final rule = habit.ruleOn(sunday < today ? sunday : today);
      final needed = math.min(rule.timesPerWeek, available);
      final done = days.where((d) => d >= start && d <= today && isDone(d));
      if (needed == 0) {
        yield _Outcome.skip;
      } else if (done.length >= needed) {
        yield _Outcome.hit;
      } else {
        yield sunday >= today ? _Outcome.skip : _Outcome.miss;
      }
    }
  }

  /// Part atteinte et part attendue sur les 7 jours finissant à [end].
  ({double achieved, double expected}) weekShare(Day end, Day today) {
    final days = Iterable.generate(7, (i) => end.addDays(i - 6)).where(
      (d) =>
          d >= firstDay &&
          !entryOn(d).isRest &&
          (d < today || (d == today && isDone(d))),
    );
    final rule = habit.ruleOn(end);
    if (rule.isWeekly) {
      final expected = math.min(rule.timesPerWeek, days.length);
      final done = math.min(days.where(isDone).length, expected);
      return (achieved: done.toDouble(), expected: expected.toDouble());
    }
    final planned = days.where(isPlanned);
    return (
      achieved: planned.fold(0, (sum, d) => sum + progressOn(d)),
      expected: planned.length.toDouble(),
    );
  }
}
