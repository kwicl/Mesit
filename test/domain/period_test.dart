import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/period.dart';

import 'helpers.dart';

void main() {
  final week = Period(PeriodKind.week, monday);

  test('bornes et navigation', () {
    final leap = Period(PeriodKind.month, Day(2028, 2, 10));
    expect(leap.days, hasLength(29));
    expect(leap.next.first, Day(2028, 3, 1));
    final december = Period(PeriodKind.month, Day(2026, 12, 31));
    expect(december.next.first, Day(2027, 1, 1));
    expect(december.next.previous.first, Day(2026, 12, 1));
    expect(Period(PeriodKind.year, Day(2026, 5, 1)).days, hasLength(365));
    expect(week.first, monday);
    expect(week.last, monday.addDays(6));
  });

  test('compte les cases cochées et attendues', () {
    final h = history({
      ...done([0, 1]),
      2: rest,
      3: const DayEntry(value: 0),
    });
    final record = TrackRecord.of(h, week, monday.addDays(4));
    expect(record.checked, 2);
    // Repos ignoré, aujourd'hui pas encore attendu.
    expect(record.expected, 3);
    expect(record.rate, closeTo(2 / 3, 0.001));
  });

  test('X fois par semaine attend son quota', () {
    final rules = [rule(frequency: FrequencyType.timesPerWeek, times: 3)];
    final record = TrackRecord.of(
      history(done([0, 1, 2, 3]), rules: rules),
      week,
      monday.addDays(10),
    );
    expect(record.checked, 4);
    expect(record.expected, 3);
    expect(record.rate, 1);

    // Dès le lundi, le quota de la semaine s'affiche en entier.
    final started = TrackRecord.of(
      history(done([0]), rules: rules),
      week,
      monday,
    );
    expect((started.checked, started.expected), (1, 3));
  });

  test('le total ne compense pas une habitude par une autre', () {
    const over = TrackRecord(checked: 6, expected: 3, credited: 3);
    const late = TrackRecord(checked: 0, expected: 3, credited: 0);
    final total = TrackRecord.sum([over, late]);
    expect(total.checked, 6);
    expect(total.rate, 0.5);
    expect(TrackRecord.sum([]).rate, isNull);
  });

  test('état de chaque case', () {
    final h = history(
      {0: const DayEntry(value: 8), 1: const DayEntry(value: 3), 2: rest},
      rules: [rule(target: 8)],
    );
    CellState at(int offset) =>
        cellState(h, monday.addDays(offset), monday.addDays(4));
    expect(
      [for (var i = -1; i < 6; i++) at(i)],
      [
        CellState.notPlanned,
        CellState.done,
        CellState.partial,
        CellState.rest,
        CellState.missed,
        CellState.pending,
        CellState.future,
      ],
    );
  });
}
