import 'dart:math' as math;

import 'package:drift/drift.dart';

import 'database.dart';
import 'settings_repository.dart';

typedef SyncRow = Map<String, Object?>;

/// Copie distante des tables synchronisées.
abstract interface class SyncRemote {
  /// Envoie des lignes. Le serveur ignore celles qu'il a en plus récent.
  Future<void> push(String table, List<SyncRow> rows);

  /// Lignes dont la `revision` dépasse [after], dans l'ordre.
  Future<List<SyncRow>> pull(String table, int after, int limit);
}

/// L'appareil contient déjà les habitudes d'un autre compte.
class OtherAccountException implements Exception {
  const OtherAccountException();
}

/// Échange les changements entre la base locale et [SyncRemote].
///
/// La ligne modifiée en dernier l'emporte. Les saisies sont un journal en
/// ajout seul : celles de deux appareils s'additionnent.
class SyncEngine {
  SyncEngine(this._db) : _settings = SettingsRepository(_db);

  /// Lignes par échange. Supabase en renvoie 1000 au plus ; une photo prise
  /// dans un navigateur pèse des centaines de Ko dans sa ligne.
  int _pageSize(TableInfo table) => table == _db.photos ? 10 : 500;

  final AppDatabase _db;
  final SettingsRepository _settings;

  /// Parents avant enfants, pour les clés étrangères.
  late final List<TableInfo> _tables = [
    _db.photos,
    _db.habits,
    _db.habitRules,
    _db.entries,
    _db.reminders,
  ];

  /// Nombre de lignes à envoyer, réémis quand il change.
  Stream<int> watchPending() {
    final counts = _tables
        .map(
          (t) =>
              '(SELECT count(*) FROM ${t.actualTableName} '
              'WHERE synced_at IS NOT updated_at)',
        )
        .join(' + ');
    return _db
        .customSelect('SELECT $counts AS n', readsFrom: _tables.toSet())
        .watchSingle()
        .map((row) => row.read<int>('n'))
        .distinct();
  }

  Future<void> sync(SyncRemote remote, String userId) async {
    final owner = await _settings.read('sync_user');
    if (owner != null && owner != userId) throw const OtherAccountException();
    if (owner == null) await _settings.write('sync_user', userId);
    for (final table in _tables) {
      await _push(remote, table);
    }
    await _pull(remote);
  }

  Future<void> _push(SyncRemote remote, TableInfo table) async {
    final name = table.actualTableName;
    while (true) {
      final rows = await _db
          .customSelect(
            'SELECT * FROM $name WHERE synced_at IS NOT updated_at '
            'ORDER BY created_at, id LIMIT ${_pageSize(table)}',
          )
          .get();
      if (rows.isEmpty) return;
      await remote.push(name, [
        for (final row in rows) {...row.data}..remove('synced_at'),
      ]);
      await _db.transaction(() async {
        for (final row in rows) {
          // Une ligne modifiée pendant l'envoi reste à envoyer.
          await _db.customUpdate(
            'UPDATE $name SET synced_at = ? WHERE id = ?',
            variables: [
              Variable<int>(row.read<int>('updated_at')),
              Variable<String>(row.read<String>('id')),
            ],
            updates: {table},
          );
        }
      });
    }
  }

  Future<void> _pull(SyncRemote remote) async {
    final received = <TableInfo, List<SyncRow>>{};
    final cursors = <TableInfo, int>{};
    // Enfants d'abord : le parent d'une ligne reçue existe alors déjà sur le
    // serveur, et fait partie de cet envoi ou d'un précédent.
    for (final table in _tables.reversed) {
      final rows = received[table] = [];
      var cursor =
          int.tryParse(await _settings.read(_cursorKey(table)) ?? '') ?? 0;
      while (true) {
        final page = await remote.pull(
          table.actualTableName,
          cursor,
          _pageSize(table),
        );
        rows.addAll(page);
        for (final row in page) {
          cursor = math.max(cursor, (row['revision']! as num).toInt());
        }
        if (page.length < _pageSize(table)) break;
      }
      cursors[table] = cursor;
    }
    if (received.values.every((rows) => rows.isEmpty)) return;
    await _db.transaction(() async {
      for (final table in _tables) {
        for (final row in received[table]!) {
          await _apply(table, row);
        }
        await _settings.write(_cursorKey(table), '${cursors[table]}');
      }
    });
  }

  Future<void> _apply(TableInfo table, SyncRow row) async {
    final columns = [
      for (final column in table.$columns)
        if (row.containsKey(column.name)) column.name,
    ];
    final name = table.actualTableName;
    await _db.customInsert(
      'INSERT INTO $name (${columns.join(', ')}, synced_at) '
      'VALUES (${List.filled(columns.length + 1, '?').join(', ')}) '
      'ON CONFLICT (id) DO UPDATE SET '
      '${[...columns, 'synced_at'].map((c) => '$c = excluded.$c').join(', ')} '
      'WHERE excluded.updated_at >= $name.updated_at',
      variables: [
        for (final column in columns) Variable(row[column]),
        Variable(row['updated_at']),
      ],
      updates: {table},
    );
  }

  static String _cursorKey(TableInfo table) =>
      'sync_cursor_${table.actualTableName}';
}
