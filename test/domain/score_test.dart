import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/score.dart';

import 'helpers.dart';

void main() {
  final sunday = monday.addDays(6);

  test('sans donnée, il n’y a pas de score', () {
    expect(globalScore([], monday), isNull);
    expect(globalScore([history({})], monday), isNull);
    expect(dayProgress([], monday), isNull);
  });

  test('tout atteint donne 100, rien donne 0', () {
    expect(globalScore([history(done(Iterable.generate(7)))], sunday), 100);
    expect(globalScore([history({})], sunday), 0);
  });

  test('un résultat partiel compte en proportion', () {
    final h = history(
      {for (var i = 0; i < 7; i++) i: const DayEntry(value: 4)},
      rules: [rule(target: 8)],
    );
    expect(globalScore([h], sunday.addDays(1), end: sunday), 50);
  });

  test('dépasser la cible ne dépasse pas 100', () {
    final h = history(
      {for (var i = 0; i < 7; i++) i: const DayEntry(value: 30)},
      rules: [rule(target: 8)],
    );
    expect(globalScore([h], sunday), 100);
  });

  test('la journée en cours ne fait pas baisser le score', () {
    expect(
      globalScore([
        history(done([0, 1, 2])),
      ], monday.addDays(3)),
      100,
    );
  });

  test('le repos est ignoré', () {
    final h = history({
      ...done([0, 1, 2, 3, 4, 5]),
      6: rest,
    });
    expect(globalScore([h], sunday.addDays(1), end: sunday), 100);
    expect(dayProgress([h], sunday), isNull);
  });

  test('X fois par semaine se mesure au quota', () {
    final rules = [rule(frequency: FrequencyType.timesPerWeek, times: 3)];
    expect(
      globalScore([
        history(done([0, 2, 4]), rules: rules),
      ], sunday),
      100,
    );
    expect(
      globalScore([
        history(done([0]), rules: rules),
      ], sunday),
      33,
    );
  });

  test('l’avancement du jour est la moyenne des habitudes comptées', () {
    final half = history(
      const {0: DayEntry(value: 4)},
      rules: [rule(target: 8)],
    );
    expect(
      dayProgress([
        history(done([0])),
        half,
      ], monday),
      0.75,
    );
  });
}
