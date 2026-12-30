import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/habit_repository.dart';
import '../data/settings_repository.dart';
import '../domain/day.dart';
import '../domain/habit_history.dart';
import '../domain/reminder_plan.dart';
import '../services/feedback_service.dart';
import '../services/photo_store.dart';
import '../services/reminder_service.dart';
import 'preferences.dart';

final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(
    ref.watch(databaseProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Jour en cours. Change à minuit et au retour dans l'app.
final todayProvider = NotifierProvider<TodayNotifier, Day>(TodayNotifier.new);

class TodayNotifier extends Notifier<Day> {
  Timer? _timer;

  @override
  Day build() {
    // Le retour au premier plan couvre la veille et le changement de fuseau.
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      _timer?.cancel();
      lifecycle.dispose();
    });
    _schedule();
    return Day.of(ref.read(clockProvider)());
  }

  void refresh() {
    state = Day.of(ref.read(clockProvider)());
    _schedule();
  }

  void _schedule() {
    final now = ref.read(clockProvider)();
    _timer?.cancel();
    _timer = Timer(
      Day.nextMidnight(now).difference(now) + const Duration(milliseconds: 50),
      refresh,
    );
  }
}

/// Jour affiché. Suit [todayProvider] tant qu'aucun jour passé n'est choisi.
final selectedDayProvider = NotifierProvider<SelectedDayNotifier, Day>(
  SelectedDayNotifier.new,
);

class SelectedDayNotifier extends Notifier<Day> {
  @override
  Day build() => ref.watch(todayProvider);

  void select(Day day) {
    if (day <= ref.read(todayProvider)) state = day;
  }
}

final historiesProvider = StreamProvider<List<HabitHistory>>(
  (ref) => ref.watch(habitRepositoryProvider).watchHistories(),
);

/// Une habitude active, ou null si elle est archivée ou supprimée.
final habitProvider = Provider.family<HabitHistory?, String>(
  (ref, id) => (ref.watch(historiesProvider).value ?? const [])
      .where((h) => h.habit.id == id)
      .firstOrNull,
);

final archivedProvider = FutureProvider<List<HabitHistory>>((ref) {
  // Archiver ou restaurer change aussi la liste active.
  ref.watch(historiesProvider);
  return ref.watch(habitRepositoryProvider).loadHistories(archived: true);
});

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  final service = FeedbackService(() => ref.read(preferencesProvider));
  ref.onDispose(service.dispose);
  return service;
});

final photoStoreProvider = Provider<PhotoStore>((_) => PhotoStore());

final photoDirectoryProvider = FutureProvider<Directory>(
  (_) => PhotoStore.directory(),
);

final reminderServiceProvider = Provider<ReminderService>(
  (_) => ReminderService(),
);

/// Reprogramme les rappels à chaque saisie, modification ou nouveau jour.
final reminderSyncProvider = Provider<void>((ref) {
  ref.watch(todayProvider);
  final histories = ref.watch(historiesProvider).value;
  if (histories == null) return;
  // Regroupe les saisies rapprochées.
  final timer = Timer(const Duration(seconds: 1), () {
    ref
        .read(reminderServiceProvider)
        .sync(planReminders(histories, ref.read(clockProvider)()));
  });
  // Au retour dans l'app, le fuseau a pu changer.
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
});

/// Augmente à chaque validation : la barre du jour pulse.
final pulseProvider = NotifierProvider<PulseNotifier, int>(PulseNotifier.new);

class PulseNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void pulse() => state++;
}
