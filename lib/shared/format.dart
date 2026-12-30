import 'package:intl/intl.dart';

import '../domain/day.dart';
import '../domain/habit.dart';
import '../domain/habit_history.dart';
import '../domain/period.dart';

const _shortDays = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _longDays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];
const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String shortDay(Day day) => _shortDays[day.weekday - 1];

String longDate(Day day) =>
    '${_longDays[day.weekday - 1]} ${day.day == 1 ? '1er' : day.day} '
    '${_months[day.month - 1]}';

String formatNumber(double value) => (NumberFormat.decimalPattern(
  'fr',
)..maximumFractionDigits = 2).format(value);

/// Lit un nombre saisi avec une virgule ou un point. Null s'il est invalide.
double? parseNumber(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value == null || value < 0 || !value.isFinite ? null : value;
}

String formatMinute(int minuteOfDay) =>
    '${(minuteOfDay ~/ 60).toString().padLeft(2, '0')}:'
    '${(minuteOfDay % 60).toString().padLeft(2, '0')}';

String formatClock(Duration duration) {
  final seconds = duration.inSeconds.abs();
  String pad(int value) => value.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600;
  final rest = '${pad(seconds % 3600 ~/ 60)}:${pad(seconds % 60)}';
  return hours > 0 ? '$hours:$rest' : rest;
}

String monthInitial(int month) => _months[month - 1][0].toUpperCase();

String capitalize(String text) => text[0].toUpperCase() + text.substring(1);

String periodLabel(Period period) {
  String dayMonth(Day day) => '${day.day} ${_months[day.month - 1]}';
  return switch (period.kind) {
    PeriodKind.week =>
      '${dayMonth(period.first)} – ${dayMonth(period.last)} ${period.last.year}',
    PeriodKind.month => capitalize(
      '${_months[period.anchor.month - 1]} ${period.anchor.year}',
    ),
    PeriodKind.year => '${period.anchor.year}',
  };
}

String frequencyLabel(HabitRule rule) => switch (rule.frequency) {
  FrequencyType.daily => 'Tous les jours',
  FrequencyType.timesPerWeek => '${rule.timesPerWeek} fois par semaine',
  FrequencyType.weekdays => [
    for (var i = 0; i < 7; i++)
      if (rule.weekdaysMask & (1 << i) != 0) _shortDays[i],
  ].join(' '),
};

String entryLabel(HabitHistory history, Day day) {
  final habit = history.habit;
  final entry = history.entryOn(day);
  if (entry.isRest) return 'Repos';
  final rule = habit.ruleOn(day);
  final week = rule.isWeekly
      ? ' · ${history.doneInWeek(day)}/${rule.timesPerWeek} cette semaine'
      : '';
  if (habit.type == TrackingType.yesNo) {
    return '${history.isDone(day) ? 'Fait' : 'À faire'}$week';
  }
  return '${formatNumber(entry.value)} / ${formatNumber(rule.target)} '
      '${habit.unit}$week';
}

String streakLabel(Streak streak) {
  final unit = streak.inWeeks ? 'semaine' : 'jour';
  return '${streak.current} $unit${streak.current > 1 ? 's' : ''}';
}

String bestStreakLabel(Streak streak) => streakLabel(
  Streak(current: streak.best, best: streak.best, inWeeks: streak.inWeeks),
);
