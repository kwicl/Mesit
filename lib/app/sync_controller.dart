import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sync_engine.dart';
import '../services/cloud.dart';
import 'providers.dart';

/// Null quand l'app est construite sans base en ligne.
final cloudProvider = Provider<Cloud?>((_) => null);

enum SyncStatus { signedOut, syncing, upToDate, offline, otherAccount }

final syncProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

/// Synchronise à l'ouverture, au retour dans l'app, après chaque changement
/// et chaque minute.
class SyncController extends Notifier<SyncStatus> {
  static const _period = Duration(minutes: 1);
  static const _debounce = Duration(seconds: 2);

  Timer? _soon;
  bool _running = false;
  bool _again = false;

  @override
  SyncStatus build() {
    final cloud = ref.watch(cloudProvider);
    if (cloud == null) return SyncStatus.signedOut;
    final engine = SyncEngine(ref.watch(databaseProvider));
    void now() => _sync(cloud, engine).ignore();

    final account = cloud.changes.listen((_) => now());
    final pending = engine.watchPending().listen((count) {
      if (count == 0) return;
      _soon?.cancel();
      _soon = Timer(_debounce, now);
    });
    final periodic = Timer.periodic(_period, (_) => now());
    final lifecycle = AppLifecycleListener(onResume: now);
    ref.onDispose(() {
      account.cancel();
      pending.cancel();
      periodic.cancel();
      _soon?.cancel();
      lifecycle.dispose();
    });
    Future.microtask(now);
    return cloud.userId == null ? SyncStatus.signedOut : SyncStatus.syncing;
  }

  Future<void> syncNow() async {
    final cloud = ref.read(cloudProvider);
    if (cloud == null) return;
    await _sync(cloud, SyncEngine(ref.read(databaseProvider)));
  }

  Future<void> _sync(Cloud cloud, SyncEngine engine) async {
    if (!ref.mounted) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        final status = await _attempt(cloud, engine);
        if (!ref.mounted) return;
        state = status;
      } while (_again);
    } finally {
      _running = false;
    }
  }

  Future<SyncStatus> _attempt(Cloud cloud, SyncEngine engine) async {
    final userId = cloud.userId;
    if (userId == null) return SyncStatus.signedOut;
    state = SyncStatus.syncing;
    try {
      await engine.sync(cloud, userId);
      return cloud.userId == null ? SyncStatus.signedOut : SyncStatus.upToDate;
    } on OtherAccountException {
      return SyncStatus.otherAccount;
    } on Exception catch (error) {
      // Les changements restent sur l'appareil et repartiront plus tard.
      debugPrint('Synchronisation reportée : $error');
      return cloud.userId == null ? SyncStatus.signedOut : SyncStatus.offline;
    }
  }
}
