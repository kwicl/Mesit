import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/day.dart';
import '../domain/entry.dart';
import '../domain/habit.dart';
import '../domain/habit_history.dart';
import 'database.dart';

class HabitRepository {
  HabitRepository(this._db, {this._now = DateTime.now});

  static const _uuid = Uuid();

  final AppDatabase _db;
  final DateTime Function() _now;

  int get _nowMs => _now().toUtc().millisecondsSinceEpoch;

  /// Habitudes actives et leur historique, réémis à chaque changement.
  Stream<List<HabitHistory>> watchHistories() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.habits,
          _db.habitRules,
          _db.entries,
          _db.reminders,
          _db.photos,
        },
      )
      .watch()
      .asyncMap((_) => loadHistories());

  Future<List<HabitHistory>> loadHistories({bool archived = false}) =>
      _db.transaction(() async {
        final habits =
            await (_db.select(_db.habits)
                  ..where(
                    (h) =>
                        h.deletedAt.isNull() &
                        (archived
                            ? h.archivedAt.isNotNull()
                            : h.archivedAt.isNull()),
                  )
                  ..orderBy([
                    (h) => OrderingTerm.asc(h.sortOrder),
                    (h) => OrderingTerm.asc(h.createdAt),
                  ]))
                .get();
        final rules = <String, List<HabitRule>>{};
        for (final row in await (_db.select(
          _db.habitRules,
        )..where((r) => r.deletedAt.isNull())).get()) {
          (rules[row.habitId] ??= []).add(
            HabitRule(
              fromDay: Day.parse(row.fromDay),
              frequency: FrequencyType.values.byName(row.frequency),
              weekdaysMask: row.weekdaysMask,
              timesPerWeek: row.timesPerWeek,
              target: row.target,
            ),
          );
        }
        final events = <String, Map<String, List<EntryEvent>>>{};
        for (final row in await (_db.select(
          _db.entries,
        )..where((e) => e.deletedAt.isNull())).get()) {
          ((events[row.habitId] ??= {})[row.day] ??= []).add(_event(row));
        }
        final reminders = <String, List<int>>{};
        for (final row in await (_db.select(
          _db.reminders,
        )..where((r) => r.deletedAt.isNull() & r.enabled)).get()) {
          (reminders[row.habitId] ??= []).add(row.minuteOfDay);
        }
        final photos = {
          for (final row in await _db.select(_db.photos).get())
            row.id: row.fileName,
        };
        return [
          for (final row in habits)
            if (rules[row.id] case final habitRules?)
              HabitHistory(
                _habit(
                  row,
                  habitRules,
                  (reminders[row.id] ?? [])..sort(),
                  photos[row.customPhotoId],
                ),
                {
                  for (final MapEntry(:key, :value)
                      in (events[row.id] ?? const {}).entries)
                    Day.parse(key): DayEntry.fold(value),
                },
              ),
        ];
      });

  Future<void> createHabit(Habit habit) => _db.transaction(() async {
    final now = _nowMs;
    await _db
        .into(_db.habits)
        .insert(
          HabitsCompanion.insert(
            id: habit.id,
            createdAt: now,
            updatedAt: now,
            name: habit.name,
            photoKey: habit.photoKey,
            customPhotoId: Value(habit.customPhotoId),
            category: habit.category,
            accentColor: habit.accentColor,
            trackingType: habit.type.name,
            unit: Value(habit.unit),
            step: Value(habit.step),
            note: Value(habit.note),
            sortOrder: Value(habit.sortOrder),
            startDay: '${habit.startDay}',
          ),
        );
    for (final rule in habit.rules) {
      await _saveRule(habit.id, rule);
    }
    await _saveReminders(habit);
  });

  /// Enregistre [habit]. Une nouvelle fréquence ou cible vaut à partir de
  /// [today] : les jours passés gardent leur règle.
  Future<void> updateHabit(Habit habit, HabitRule rule, Day today) =>
      _db.transaction(() async {
        await _updateHabits(
          [habit.id],
          HabitsCompanion(
            name: Value(habit.name),
            photoKey: Value(habit.photoKey),
            customPhotoId: Value(habit.customPhotoId),
            category: Value(habit.category),
            accentColor: Value(habit.accentColor),
            unit: Value(habit.unit),
            step: Value(habit.step),
            note: Value(habit.note),
          ),
        );
        if (!habit.ruleOn(today).sameSettings(rule)) {
          final from = habit.startDay > today ? habit.startDay : today;
          await _saveRule(
            habit.id,
            HabitRule(
              fromDay: from,
              frequency: rule.frequency,
              weekdaysMask: rule.weekdaysMask,
              timesPerWeek: rule.timesPerWeek,
              target: rule.target,
            ),
          );
        }
        await _saveReminders(habit);
      });

  Future<void> reorder(List<String> habitIds) => _db.transaction(() async {
    for (final (index, id) in habitIds.indexed) {
      await _updateHabits([id], HabitsCompanion(sortOrder: Value(index)));
    }
  });

  Future<void> setArchived(String habitId, bool archived) => _updateHabits([
    habitId,
  ], HabitsCompanion(archivedAt: Value(archived ? _nowMs : null)));

  /// Suppression logique : la ligne reste pour prévenir les autres appareils.
  Future<void> deleteHabit(String habitId) =>
      _updateHabits([habitId], HabitsCompanion(deletedAt: Value(_nowMs)));

  /// Déclare une photo personnelle déjà copiée dans l'app.
  Future<String> addPhoto(String fileName) async {
    final id = _uuid.v4();
    final now = _nowMs;
    await _db
        .into(_db.photos)
        .insert(
          PhotosCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            fileName: fileName,
          ),
        );
    return id;
  }

  Future<void> _updateHabits(List<String> ids, HabitsCompanion changes) =>
      (_db.update(_db.habits)..where((h) => h.id.isIn(ids))).write(
        changes.copyWith(updatedAt: Value(_nowMs)),
      );

  Future<void> _saveRule(String habitId, HabitRule rule) {
    final now = _nowMs;
    final row = HabitRulesCompanion.insert(
      // Identifiant stable : deux appareils modifiant la même règle le même
      // jour écrivent la même ligne.
      id: '$habitId:${rule.fromDay}',
      createdAt: now,
      updatedAt: now,
      habitId: habitId,
      fromDay: '${rule.fromDay}',
      frequency: rule.frequency.name,
      weekdaysMask: Value(rule.weekdaysMask),
      timesPerWeek: Value(rule.timesPerWeek),
      target: Value(rule.target),
    );
    return _db
        .into(_db.habitRules)
        .insert(
          row,
          onConflict: DoUpdate(
            (_) => row.copyWith(createdAt: const Value.absent()),
          ),
        );
  }

  Future<void> _saveReminders(Habit habit) async {
    final now = _nowMs;
    final wanted = habit.reminders.toSet();
    await (_db.update(_db.reminders)..where(
          (r) =>
              r.habitId.equals(habit.id) &
              r.deletedAt.isNull() &
              r.minuteOfDay.isNotIn(wanted),
        ))
        .write(
          RemindersCompanion(updatedAt: Value(now), deletedAt: Value(now)),
        );
    for (final minute in wanted) {
      await _db
          .into(_db.reminders)
          .insert(
            RemindersCompanion.insert(
              id: '${habit.id}:$minute',
              createdAt: now,
              updatedAt: now,
              habitId: habit.id,
              minuteOfDay: minute,
            ),
            onConflict: DoUpdate(
              (_) => RemindersCompanion(
                updatedAt: Value(now),
                deletedAt: const Value(null),
                enabled: const Value(true),
              ),
            ),
          );
    }
  }

  /// Enregistre une saisie. [id] rend l'opération rejouable sans doublon.
  Future<void> record(
    String habitId,
    Day day,
    EntryKind kind, {
    double amount = 0,
    String? id,
  }) => _db.transaction(() async {
    final latest = _db.entries.createdAt.max();
    final query = _db.selectOnly(_db.entries)
      ..addColumns([latest])
      ..where(
        _db.entries.habitId.equals(habitId) & _db.entries.day.equals('$day'),
      );
    final last = (await query.getSingle()).read(latest);
    // Toujours après la dernière saisie connue, même si l'horloge recule.
    final at = math.max(_nowMs, (last ?? 0) + 1);
    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: id ?? _uuid.v4(),
            createdAt: at,
            updatedAt: at,
            habitId: habitId,
            day: '$day',
            kind: kind.name,
            amount: Value(amount),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  });

  /// Validation en un appui.
  ///
  /// Un compteur avance d'un pas. Les autres types passent à la cible, ou
  /// reviennent à zéro s'ils sont déjà atteints.
  Future<void> tap(HabitHistory history, Day day) {
    final habit = history.habit;
    if (habit.type == TrackingType.counter) {
      return record(habit.id, day, EntryKind.add, amount: habit.step);
    }
    return record(
      habit.id,
      day,
      EntryKind.set,
      amount: history.isDone(day) ? 0 : habit.ruleOn(day).target,
    );
  }

  /// Annule un [tap] en revenant à l'état [previous].
  Future<void> undoTap(Habit habit, Day day, DayEntry previous) async {
    if (habit.type == TrackingType.counter) {
      // Retirer le pas préserve un ajout arrivé entre-temps.
      await record(habit.id, day, EntryKind.add, amount: -habit.step);
    } else {
      await record(habit.id, day, EntryKind.set, amount: previous.value);
    }
    if (previous.isRest) await record(habit.id, day, EntryKind.rest);
  }

  static EntryEvent _event(EntryRow row) => EntryEvent(
    id: row.id,
    kind: EntryKind.values.byName(row.kind),
    amount: row.amount,
    at: row.createdAt,
  );

  static Habit _habit(
    HabitRow row,
    List<HabitRule> rules,
    List<int> reminders,
    String? photoFile,
  ) => Habit(
    id: row.id,
    name: row.name,
    photoKey: row.photoKey,
    customPhotoId: row.customPhotoId,
    customPhotoFile: photoFile,
    reminders: reminders,
    category: row.category,
    accentColor: row.accentColor,
    type: TrackingType.values.byName(row.trackingType),
    unit: row.unit,
    step: row.step,
    note: row.note,
    sortOrder: row.sortOrder,
    startDay: Day.parse(row.startDay),
    rules: rules,
  );
}
