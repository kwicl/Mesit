import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/habit_history.dart';

/// Lundi.
final monday = Day(2026, 3, 2);

const rest = DayEntry(isRest: true);

HabitRule rule({
  Day? from,
  FrequencyType frequency = FrequencyType.daily,
  int mask = HabitRule.everyDay,
  int times = 7,
  double target = 1,
}) => HabitRule(
  fromDay: from ?? monday,
  frequency: frequency,
  weekdaysMask: mask,
  timesPerWeek: times,
  target: target,
);

/// Historique dont les clés sont des décalages en jours depuis [monday].
HabitHistory history(
  Map<int, DayEntry> entries, {
  List<HabitRule>? rules,
  Day? start,
  TrackingType type = TrackingType.yesNo,
}) => HabitHistory(
  Habit(
    id: 'h',
    name: 'Test',
    photoKey: 'gym',
    category: 'Sport',
    accentColor: 0xFFFF8A3D,
    type: type,
    startDay: start ?? monday,
    rules: rules ?? [rule()],
  ),
  entries.map((offset, entry) => MapEntry(monday.addDays(offset), entry)),
);

Map<int, DayEntry> done(Iterable<int> offsets) => {
  for (final offset in offsets) offset: const DayEntry(value: 1),
};
