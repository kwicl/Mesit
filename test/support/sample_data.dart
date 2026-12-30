import 'dart:math';

import 'package:mesit/data/habit_repository.dart';
import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';

/// Six habitudes et leur historique, pour les tests et la démo.
Future<void> seedSampleData(
  HabitRepository repository,
  Day today, {
  int days = 60,
}) async {
  final start = today.addDays(-days);
  final random = Random(7);
  for (final habit in _habits(start)) {
    await repository.createHabit(habit);
    final target = habit.rules.first.target;
    for (var day = start; day < today; day = day.addDays(1)) {
      if (!habit.rules.first.includes(day)) continue;
      final roll = random.nextDouble();
      if (roll > 0.86) continue;
      if (roll > 0.83) {
        await repository.record(habit.id, day, EntryKind.rest);
        continue;
      }
      final partial = roll > 0.70 && habit.type != TrackingType.yesNo;
      await repository.record(
        habit.id,
        day,
        EntryKind.set,
        amount: partial ? (target / 2).ceilToDouble() : target,
      );
    }
  }
}

List<Habit> _habits(Day start) {
  var order = 0;
  Habit habit(
    String name,
    String photo,
    String category,
    int color,
    TrackingType type, {
    double target = 1,
    String unit = '',
    FrequencyType frequency = FrequencyType.daily,
    int mask = HabitRule.everyDay,
    int times = 7,
  }) => Habit(
    id: photo,
    name: name,
    photoKey: photo,
    category: category,
    accentColor: color,
    type: type,
    unit: unit,
    sortOrder: order++,
    startDay: start,
    rules: [
      HabitRule(
        fromDay: start,
        frequency: frequency,
        weekdaysMask: mask,
        timesPerWeek: times,
        target: target,
      ),
    ],
  );

  return [
    habit(
      'Méditation',
      'meditation',
      'Esprit',
      0xFF0B6B4C,
      TrackingType.duration,
      target: 10,
      unit: 'min',
    ),
    habit(
      'Boire de l’eau',
      'water',
      'Santé',
      0xFF2F6FA8,
      TrackingType.counter,
      target: 8,
      unit: 'verres',
    ),
    habit(
      'Musculation',
      'gym',
      'Sport',
      0xFF52636E,
      TrackingType.yesNo,
      frequency: FrequencyType.timesPerWeek,
      times: 3,
    ),
    habit(
      'Lecture',
      'reading',
      'Esprit',
      0xFF946200,
      TrackingType.value,
      target: 20,
      unit: 'pages',
    ),
    habit(
      'Course à pied',
      'running',
      'Sport',
      0xFFB1502F,
      TrackingType.value,
      target: 5,
      unit: 'km',
      frequency: FrequencyType.weekdays,
      mask: HabitRule.maskOf(const [1, 3, 6]),
    ),
    habit(
      'Dormir avant 23 h',
      'sleep',
      'Santé',
      0xFF5B55B5,
      TrackingType.yesNo,
    ),
  ];
}
