import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';

import 'helpers.dart';

void main() {
  group('fréquences', () {
    test('jours choisis', () {
      final h = history(
        {},
        rules: [
          rule(
            frequency: FrequencyType.weekdays,
            mask: HabitRule.maskOf(const [1, 3, 7]),
          ),
        ],
      );
      final planned = [
        for (var i = 0; i < 7; i++) h.isPlanned(monday.addDays(i)),
      ];
      expect(planned, [true, false, true, false, false, false, true]);
    });

    test('rien n’est prévu avant le début, sauf saisie antérieure', () {
      expect(history({}).isPlanned(monday.addDays(-1)), isFalse);
      expect(history(done([-2])).isPlanned(monday.addDays(-1)), isTrue);
    });

    test('X fois par semaine ne pénalise pas un jour sans saisie', () {
      final h = history(
        done([1]),
        rules: [rule(frequency: FrequencyType.timesPerWeek, times: 3)],
      );
      expect(h.countsOn(monday), isFalse);
      expect(h.countsOn(monday.addDays(1)), isTrue);
      expect(h.doneInWeek(monday.addDays(6)), 1);
    });

    test('changer la cible ne réécrit pas le passé', () {
      final h = history(
        const {0: DayEntry(value: 8), 1: DayEntry(value: 8)},
        rules: [
          rule(target: 8),
          rule(from: monday.addDays(1), target: 10),
        ],
      );
      expect(h.isDone(monday), isTrue);
      expect(h.isDone(monday.addDays(1)), isFalse);
      expect(h.progressOn(monday.addDays(1)), 0.8);
    });
  });

  group('séries en jours', () {
    test('la journée en cours ne casse pas la série', () {
      final streak = history(done([0, 1, 2])).streak(monday.addDays(3));
      expect(streak.current, 3);
      expect(streak.inWeeks, isFalse);
    });

    test('un jour manqué casse la série et garde la meilleure', () {
      final streak = history(done([0, 1, 2, 4])).streak(monday.addDays(4));
      expect(streak.current, 1);
      expect(streak.best, 3);
    });

    test('le repos ne casse pas et n’allonge pas la série', () {
      final streak = history({
        ...done([0, 1, 3]),
        2: rest,
      }).streak(monday.addDays(3));
      expect(streak.current, 3);
    });

    test('un résultat partiel casse la série', () {
      final streak = history(
        const {
          0: DayEntry(value: 8),
          1: DayEntry(value: 4),
          2: DayEntry(value: 8),
        },
        rules: [rule(target: 8)],
      ).streak(monday.addDays(2));
      expect(streak.current, 1);
    });

    test('les jours non prévus sont ignorés', () {
      final streak = history(
        done([0, 2, 4, 7]),
        rules: [
          rule(
            frequency: FrequencyType.weekdays,
            mask: HabitRule.maskOf(const [1, 3, 5]),
          ),
        ],
      ).streak(monday.addDays(8));
      expect(streak.current, 4);
    });

    test('corriger un jour passé répare la série', () {
      final today = monday.addDays(4);
      expect(history(done([0, 1, 3, 4])).streak(today).current, 2);
      expect(history(done([0, 1, 2, 3, 4])).streak(today).current, 5);
    });
  });

  group('séries en semaines', () {
    final rules = [rule(frequency: FrequencyType.timesPerWeek, times: 3)];

    test('la semaine en cours ne casse pas la série', () {
      final streak = history(
        done([0, 2, 4, 8, 10, 12, 14]),
        rules: rules,
      ).streak(monday.addDays(15));
      expect(streak.current, 2);
      expect(streak.inWeeks, isTrue);
    });

    test('la semaine en cours compte dès que le quota est atteint', () {
      final streak = history(
        done([0, 1, 2]),
        rules: rules,
      ).streak(monday.addDays(2));
      expect(streak.current, 1);
    });

    test('une semaine incomplète casse la série', () {
      final streak = history(
        done([0, 1, 2, 7, 8, 14, 15, 16]),
        rules: rules,
      ).streak(monday.addDays(20));
      expect(streak.current, 1);
    });

    test('une semaine entière de repos est ignorée', () {
      final streak = history({
        ...done([0, 1, 2, 14, 15, 16]),
        for (var i = 7; i < 14; i++) i: rest,
      }, rules: rules).streak(monday.addDays(20));
      expect(streak.current, 2);
    });

    test('passer de jours à semaines repart d’une nouvelle série', () {
      final streak = history(
        done([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]),
        rules: [
          rule(),
          rule(
            from: monday.addDays(7),
            frequency: FrequencyType.timesPerWeek,
            times: 3,
          ),
        ],
      ).streak(monday.addDays(9));
      expect(streak.current, 1);
      expect(streak.inWeeks, isTrue);
    });
  });
}
