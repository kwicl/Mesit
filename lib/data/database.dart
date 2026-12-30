import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Colonnes communes à toute ligne synchronisée. Dates en millisecondes UTC.
mixin SyncedRow on Table {
  TextColumn get id => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  /// Suppression logique, pour la propager aux autres appareils.
  IntColumn get deletedAt => integer().nullable()();

  /// Valeur de [updatedAt] au dernier envoi. Différente = à envoyer.
  IntColumn get syncedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('HabitRow')
class Habits extends Table with SyncedRow {
  TextColumn get name => text()();
  TextColumn get photoKey => text()();
  TextColumn get customPhotoId => text().nullable().references(Photos, #id)();
  TextColumn get category => text()();
  IntColumn get accentColor => integer()();
  TextColumn get trackingType => text()();
  TextColumn get unit => text().withDefault(const Constant(''))();
  RealColumn get step => real().withDefault(const Constant(1))();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get startDay => text()();
  IntColumn get archivedAt => integer().nullable()();
}

/// Fréquence et cible, versionnées par date de début.
@DataClassName('HabitRuleRow')
class HabitRules extends Table with SyncedRow {
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get fromDay => text()();
  TextColumn get frequency => text()();
  IntColumn get weekdaysMask => integer().withDefault(const Constant(127))();
  IntColumn get timesPerWeek => integer().withDefault(const Constant(7))();
  RealColumn get target => real().withDefault(const Constant(1))();
}

/// Photos personnelles. Le fichier reste sur l'appareil.
@DataClassName('PhotoRow')
class Photos extends Table with SyncedRow {
  TextColumn get fileName => text()();
  TextColumn get remotePath => text().nullable()();
}

/// Journal des saisies, en ajout seul.
@DataClassName('EntryRow')
@TableIndex(name: 'entries_habit_day', columns: {#habitId, #day})
class Entries extends Table with SyncedRow {
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get day => text()();
  TextColumn get kind => text()();
  RealColumn get amount => real().withDefault(const Constant(0))();
}

@DataClassName('ReminderRow')
class Reminders extends Table with SyncedRow {
  TextColumn get habitId => text().references(Habits, #id)();
  IntColumn get minuteOfDay => integer()();
  IntColumn get weekdaysMask => integer().withDefault(const Constant(127))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
}

@DataClassName('GoalRow')
class Goals extends Table with SyncedRow {
  TextColumn get name => text()();
  TextColumn get unit => text().withDefault(const Constant(''))();
  RealColumn get startValue => real().withDefault(const Constant(0))();
  RealColumn get targetValue => real()();

  /// `sum` : cumul (km parcourus). `latest` : dernière valeur (poids).
  TextColumn get progressMode => text().withDefault(const Constant('sum'))();
  TextColumn get startDay => text()();
  TextColumn get deadline => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get archivedAt => integer().nullable()();
}

@DataClassName('MilestoneRow')
class Milestones extends Table with SyncedRow {
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get name => text()();
  RealColumn get value => real()();
  TextColumn get dueDay => text().nullable()();
}

@DataClassName('GoalHabitRow')
class GoalHabits extends Table with SyncedRow {
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get habitId => text().references(Habits, #id)();
}

/// Progression saisie à la main, pour un objectif sans habitude liée.
@DataClassName('GoalEntryRow')
class GoalEntries extends Table with SyncedRow {
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get day => text()();
  TextColumn get kind => text()();
  RealColumn get amount => real()();
}

/// Réglages propres à cet appareil, non synchronisés.
@DataClassName('SettingRow')
class LocalSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Habits,
    HabitRules,
    Photos,
    Entries,
    Reminders,
    Goals,
    Milestones,
    GoalHabits,
    GoalEntries,
    LocalSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'mesit',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
