import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/entry.dart';

EntryEvent event(String id, EntryKind kind, int at, [double amount = 0]) =>
    EntryEvent(id: id, kind: kind, at: at, amount: amount);

void main() {
  test('deux appareils ajoutent +1 hors ligne : rien n’est perdu', () {
    final phone = [event('a', EntryKind.add, 1, 1)];
    final pc = [event('b', EntryKind.add, 1, 1)];
    expect(DayEntry.fold([...phone, ...pc]).value, 2);
    expect(DayEntry.fold([...pc, ...phone]).value, 2);
  });

  test('une saisie reçue deux fois ne compte qu’une fois', () {
    final add = event('a', EntryKind.add, 1, 1);
    expect(DayEntry.fold([add, add]).value, 1);
  });

  test('l’ordre de réception ne change pas le résultat', () {
    final events = [
      event('a', EntryKind.add, 1, 5),
      event('b', EntryKind.set, 2, 3),
      event('c', EntryKind.add, 3, 1),
    ];
    expect(DayEntry.fold(events).value, 4);
    expect(DayEntry.fold(events.reversed).value, 4);
  });

  test('la valeur ne devient jamais négative', () {
    expect(DayEntry.fold([event('a', EntryKind.add, 1, -3)]).value, 0);
  });

  test('le repos garde la valeur et une saisie l’enlève', () {
    final resting = [
      event('a', EntryKind.add, 1, 2),
      event('b', EntryKind.rest, 2),
    ];
    expect(DayEntry.fold(resting), const DayEntry(value: 2, isRest: true));
    expect(
      DayEntry.fold([...resting, event('c', EntryKind.unrest, 3)]),
      const DayEntry(value: 2),
    );
    expect(
      DayEntry.fold([...resting, event('c', EntryKind.add, 3, 1)]),
      const DayEntry(value: 3),
    );
  });
}
