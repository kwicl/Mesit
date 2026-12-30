import 'dart:math' as math;

import 'day.dart';
import 'habit_history.dart';

enum PeriodKind { week, month, year }

/// Semaine, mois ou année contenant [anchor].
class Period {
  const Period(this.kind, this.anchor);

  final PeriodKind kind;
  final Day anchor;

  Day get first => switch (kind) {
    PeriodKind.week => anchor.monday,
    PeriodKind.month => Day(anchor.year, anchor.month, 1),
    PeriodKind.year => Day(anchor.year, 1, 1),
  };

  Day get last => next.first.addDays(-1);

  Period get next => switch (kind) {
    PeriodKind.week => Period(kind, first.addDays(7)),
    PeriodKind.month => Period(kind, Day(anchor.year, anchor.month + 1, 1)),
    PeriodKind.year => Period(kind, Day(anchor.year + 1, 1, 1)),
  };

  Period get previous => Period(kind, first.addDays(-1));

  Iterable<Day> get days =>
      Iterable.generate(last.differenceInDays(first) + 1, first.addDays);
}

/// Aspect d'une case du suivi.
enum CellState { done, partial, rest, missed, pending, notPlanned, future }

CellState cellState(HabitHistory history, Day day, Day today) {
  if (day > today) return CellState.future;
  if (history.entryOn(day).isRest) return CellState.rest;
  if (history.isDone(day)) return CellState.done;
  if (history.progressOn(day) > 0) return CellState.partial;
  if (!history.isPlanned(day)) return CellState.notPlanned;
  if (day == today) return CellState.pending;
  // « X fois par semaine » n'impose aucun jour : rien n'est manqué.
  return history.habit.ruleOn(day).isWeekly
      ? CellState.notPlanned
      : CellState.missed;
}

/// Cases cochées et cases attendues sur une période.
class TrackRecord {
  const TrackRecord({
    required this.checked,
    required this.expected,
    required this.credited,
  });

  factory TrackRecord.of(HabitHistory history, Period period, Day today) {
    var checked = 0;
    var planned = 0;
    var weekly = 0.0;
    for (final day in period.days) {
      if (day > today) break;
      final done = history.isDone(day);
      if (done) checked++;
      if (!history.isPlanned(day) || history.entryOn(day).isRest) continue;
      // La journée en cours n'est attendue qu'une fois atteinte.
      if (day == today && !done) continue;
      final rule = history.habit.ruleOn(day);
      if (rule.isWeekly) {
        weekly += rule.timesPerWeek / 7;
      } else {
        planned++;
      }
    }
    // Sur une semaine, le quota s'affiche en entier dès le lundi.
    final rule = history.habit.ruleOn(
      period.last < today ? period.last : today,
    );
    final expected = period.kind == PeriodKind.week && rule.isWeekly
        ? math.min(rule.timesPerWeek, _openDays(history, period))
        : planned + weekly.round();
    return TrackRecord(
      checked: checked,
      expected: expected,
      credited: math.min(checked, expected),
    );
  }

  static int _openDays(HabitHistory history, Period period) => period.days
      .where((d) => d >= history.firstDay && !history.entryOn(d).isRest)
      .length;

  factory TrackRecord.sum(Iterable<TrackRecord> records) {
    var checked = 0;
    var expected = 0;
    var credited = 0;
    for (final record in records) {
      checked += record.checked;
      expected += record.expected;
      credited += record.credited;
    }
    return TrackRecord(
      checked: checked,
      expected: expected,
      credited: credited,
    );
  }

  final int checked;
  final int expected;

  /// Cases cochées, plafonnées à l'attendu de chaque habitude : dépasser l'une
  /// ne cache pas le retard d'une autre.
  final int credited;

  /// De 0 à 1. Null si rien n'était attendu.
  double? get rate => expected == 0 ? null : credited / expected;
}
