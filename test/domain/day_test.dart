import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/day.dart';

void main() {
  test('le jour change à minuit local, pas à minuit UTC', () {
    const paris = Duration(hours: 1);
    expect(
      Day.fromInstant(DateTime.utc(2026, 1, 10, 22, 59, 59), paris),
      Day(2026, 1, 10),
    );
    expect(
      Day.fromInstant(DateTime.utc(2026, 1, 10, 23), paris),
      Day(2026, 1, 11),
    );
  });

  test('un même instant donne deux jours selon le fuseau', () {
    final instant = DateTime.utc(2026, 7, 1, 3);
    expect(
      Day.fromInstant(instant, const Duration(hours: -4)),
      Day(2026, 6, 30),
    );
    expect(Day.fromInstant(instant, const Duration(hours: 9)), Day(2026, 7, 1));
    expect(
      Day.fromInstant(
        DateTime.utc(2026, 7, 1, 18, 30),
        const Duration(hours: 5, minutes: 30),
      ),
      Day(2026, 7, 2),
    );
  });

  test('les jours de changement d’heure comptent pour un seul jour', () {
    // Passage à l'heure d'été puis d'hiver, en Europe.
    for (final day in [Day(2026, 3, 29), Day(2026, 10, 25)]) {
      expect(day.addDays(1).differenceInDays(day), 1);
      expect(day.addDays(1).addDays(-1), day);
    }
    // 29 mars : +1 h avant 1 h UTC, +2 h ensuite.
    expect(
      Day.fromInstant(
        DateTime.utc(2026, 3, 29, 21, 59),
        const Duration(hours: 2),
      ),
      Day(2026, 3, 29),
    );
    expect(
      Day.fromInstant(DateTime.utc(2026, 3, 29, 22), const Duration(hours: 2)),
      Day(2026, 3, 30),
    );
  });

  test('fins de mois, année bissextile et semaine', () {
    expect(Day(2028, 2, 28).addDays(1), Day(2028, 2, 29));
    expect(Day(2026, 12, 31).addDays(1), Day(2027, 1, 1));
    expect(Day(2026, 3, 8).monday, Day(2026, 3, 2));
    expect(Day(2026, 3, 2).monday, Day(2026, 3, 2));
  });

  test('le texte est réversible', () {
    expect('${Day(2026, 3, 2)}', '2026-03-02');
    expect(Day.parse('2026-03-02'), Day(2026, 3, 2));
  });

  test('minuit suivant', () {
    expect(
      Day.nextMidnight(DateTime(2026, 12, 31, 23, 59)),
      DateTime(2027, 1, 1),
    );
    expect(Day.nextMidnight(DateTime(2026, 5, 1)), DateTime(2026, 5, 2));
  });
}
