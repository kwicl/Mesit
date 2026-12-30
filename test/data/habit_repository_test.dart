import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/data/database.dart';
import 'package:mesit/data/habit_repository.dart';
import 'package:mesit/data/settings_repository.dart';
import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/habit_history.dart';

import '../support/sample_data.dart';

void main() {
  final today = Day(2026, 3, 2);
  late AppDatabase db;
  late HabitRepository repository;

  Habit habit(TrackingType type, {double target = 1}) => Habit(
    id: 'h',
    name: 'Eau',
    photoKey: 'water',
    category: 'Santé',
    accentColor: 0xFFFF8A3D,
    type: type,
    startDay: today,
    rules: [
      HabitRule(fromDay: today, frequency: FrequencyType.daily, target: target),
    ],
  );

  Future<HabitHistory> load() async =>
      (await repository.loadHistories()).single;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = HabitRepository(db);
  });
  tearDown(() => db.close());

  test('un compteur avance à chaque appui et s’annule', () async {
    await repository.createHabit(habit(TrackingType.counter, target: 8));
    await repository.tap(await load(), today);
    final before = (await load()).entryOn(today);
    await repository.tap(await load(), today);
    expect((await load()).entryOn(today).value, 2);
    await repository.undoTap((await load()).habit, today, before);
    expect((await load()).entryOn(today).value, 1);
  });

  test('un appui atteint la cible, un second remet à zéro', () async {
    await repository.createHabit(habit(TrackingType.duration, target: 30));
    await repository.tap(await load(), today);
    expect((await load()).isDone(today), isTrue);
    await repository.tap(await load(), today);
    expect((await load()).entryOn(today).value, 0);
  });

  test('annuler rend la valeur précise et le repos', () async {
    await repository.createHabit(habit(TrackingType.value, target: 5));
    await repository.record('h', today, EntryKind.set, amount: 7.2);
    await repository.record('h', today, EntryKind.rest);
    final before = (await load()).entryOn(today);
    await repository.tap(await load(), today);
    await repository.undoTap((await load()).habit, today, before);
    expect((await load()).entryOn(today), before);
  });

  test('rejouer la même saisie ne crée pas de doublon', () async {
    await repository.createHabit(habit(TrackingType.counter, target: 8));
    for (var i = 0; i < 2; i++) {
      await repository.record('h', today, EntryKind.add, amount: 1, id: 'w1');
    }
    expect((await load()).entryOn(today).value, 1);
  });

  test('la dernière saisie gagne même si l’horloge recule', () async {
    var now = DateTime.utc(2026, 3, 2, 12);
    repository = HabitRepository(db, now: () => now);
    await repository.createHabit(habit(TrackingType.value, target: 5));
    await repository.record('h', today, EntryKind.set, amount: 3);
    now = DateTime.utc(2026, 3, 2, 9);
    await repository.record('h', today, EntryKind.set, amount: 4);
    expect((await load()).entryOn(today).value, 4);
  });

  test('watchHistories réémet après une saisie', () async {
    await repository.createHabit(habit(TrackingType.yesNo));
    final done = repository.watchHistories().map(
      (list) => list.single.isDone(today),
    );
    final expectation = expectLater(done, emitsInOrder([false, true]));
    await pumpEventQueue();
    await repository.tap(await load(), today);
    await expectation;
  });

  test('les données survivent à la fermeture de la base', () async {
    final dir = await Directory.systemTemp.createTemp('mesit_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/mesit.sqlite');
    final first = AppDatabase(NativeDatabase(file));
    await HabitRepository(first).createHabit(habit(TrackingType.yesNo));
    await HabitRepository(first).record('h', today, EntryKind.set, amount: 1);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    final reloaded = await HabitRepository(second).loadHistories();
    await second.close();
    expect(reloaded.single.isDone(today), isTrue);
  });

  Habit copy(Habit habit, {String? name, List<int>? reminders}) => Habit(
    id: habit.id,
    name: name ?? habit.name,
    photoKey: habit.photoKey,
    category: habit.category,
    accentColor: habit.accentColor,
    type: habit.type,
    startDay: habit.startDay,
    rules: habit.rules,
    reminders: reminders ?? habit.reminders,
  );

  test('modifier garde la règle des jours passés', () async {
    await repository.createHabit(habit(TrackingType.counter, target: 8));
    final tomorrow = today.addDays(1);
    HabitRule rule(double target) => HabitRule(
      fromDay: tomorrow,
      frequency: FrequencyType.daily,
      target: target,
    );
    final original = (await load()).habit;
    await repository.updateHabit(
      copy(original, name: 'Thé'),
      rule(5),
      tomorrow,
    );
    // Une seconde modification le même jour remplace la première.
    await repository.updateHabit(
      copy(original, name: 'Thé'),
      rule(6),
      tomorrow,
    );
    final updated = (await load()).habit;
    expect(updated.name, 'Thé');
    expect(updated.rules, hasLength(2));
    expect(updated.ruleOn(today).target, 8);
    expect(updated.ruleOn(tomorrow).target, 6);
  });

  test('les rappels s’ajoutent, se retirent et reviennent', () async {
    final base = habit(TrackingType.yesNo);
    await repository.createHabit(copy(base, reminders: [480, 1200]));
    expect((await load()).habit.reminders, [480, 1200]);
    Future<void> save(List<int> reminders) => repository.updateHabit(
      copy(base, reminders: reminders),
      base.rules.first,
      today,
    );
    await save([1200]);
    expect((await load()).habit.reminders, [1200]);
    await save([]);
    expect((await load()).habit.reminders, isEmpty);
    await save([480]);
    expect((await load()).habit.reminders, [480]);
  });

  test('réordonner, archiver, restaurer, supprimer', () async {
    await seedSampleData(repository, today, days: 3);
    Future<List<String>> ids({bool archived = false}) async => [
      for (final h in await repository.loadHistories(archived: archived))
        h.habit.id,
    ];
    final reversed = (await ids()).reversed.toList();
    await repository.reorder(reversed);
    expect(await ids(), reversed);

    final entries = (await repository.loadHistories()).first.entries;
    await repository.setArchived(reversed.first, true);
    expect(await ids(), reversed.skip(1));
    expect(await ids(archived: true), [reversed.first]);
    await repository.setArchived(reversed.first, false);
    expect((await repository.loadHistories()).first.entries, entries);

    await repository.deleteHabit(reversed.first);
    expect(await ids(), reversed.skip(1));
    expect(await ids(archived: true), isEmpty);
  });

  test('la photo personnelle est liée à l’habitude', () async {
    final photoId = await repository.addPhoto('moi.jpg');
    final base = habit(TrackingType.yesNo);
    await repository.createHabit(
      Habit(
        id: base.id,
        name: base.name,
        photoKey: base.photoKey,
        customPhotoId: photoId,
        category: base.category,
        accentColor: base.accentColor,
        type: base.type,
        startDay: base.startDay,
        rules: base.rules,
      ),
    );
    expect((await load()).habit.customPhotoFile, 'moi.jpg');
  });

  test('les réglages se relisent', () async {
    final settings = SettingsRepository(db);
    expect(await settings.read('volume'), isNull);
    await settings.write('volume', '0.3');
    await settings.write('volume', '0.8');
    expect(await settings.read('volume'), '0.8');
  });
}
