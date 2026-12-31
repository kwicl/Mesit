import 'dart:async';

import 'package:mesit/data/sync_engine.dart';
import 'package:mesit/services/cloud.dart';

/// Reproduit supabase/schema.sql en mémoire, pour un seul compte.
class FakeCloud implements Cloud {
  FakeCloud({this.userId});

  static const password = 'secret-de-test';

  final tables = <String, Map<String, SyncRow>>{};
  final _changes = StreamController<void>.broadcast();
  var _revision = 0;

  /// Simule une coupure réseau.
  bool offline = false;

  /// Appelé avant chaque envoi accepté.
  Future<void> Function()? onPush;

  @override
  String? userId;

  @override
  String? get email => userId == null ? null : 'moi@exemple.test';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> signIn(String email, String password) async {
    if (offline) throw Exception('hors ligne');
    if (password != FakeCloud.password) throw const WrongCredentialsException();
    userId = 'moi';
    _changes.add(null);
  }

  @override
  Future<void> signOut() async {
    userId = null;
    _changes.add(null);
  }

  @override
  Future<void> push(String table, List<SyncRow> rows) async {
    if (offline) throw Exception('hors ligne');
    await onPush?.call();
    final stored = tables[table] ??= {};
    for (final row in rows) {
      final id = row['id']! as String;
      final old = stored[id];
      if (old != null &&
          (row['updated_at']! as int) <= (old['updated_at']! as int)) {
        continue;
      }
      stored[id] = {...?old, ...row, 'user_id': 'moi', 'revision': ++_revision};
    }
  }

  @override
  Future<List<SyncRow>> pull(String table, int after, int limit) async {
    if (offline) throw Exception('hors ligne');
    final rows = [
      for (final row in (tables[table] ?? const {}).values)
        if ((row['revision']! as int) > after) {...row},
    ]..sort((a, b) => (a['revision']! as int).compareTo(b['revision']! as int));
    return rows.take(limit).toList();
  }
}
