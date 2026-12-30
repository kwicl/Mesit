import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/day.dart';
import '../domain/entry.dart';
import '../domain/habit_history.dart';
import '../domain/running_timer.dart';
import 'providers.dart';

/// Minuteur en cours, conservé même si l'app est fermée.
final timerProvider = AsyncNotifierProvider<TimerController, RunningTimer?>(
  TimerController.new,
);

class TimerController extends AsyncNotifier<RunningTimer?> {
  static const _key = 'running_timer';

  /// En dessous, c'est un appui par erreur.
  static const _minimum = Duration(seconds: 5);

  DateTime get _now => ref.read(clockProvider)();

  @override
  Future<RunningTimer?> build() async {
    final saved = await ref.watch(settingsRepositoryProvider).read(_key);
    return saved == null || saved.isEmpty ? null : RunningTimer.decode(saved);
  }

  /// Démarre pour [history], ou garde le minuteur s'il tourne déjà pour elle.
  Future<void> start(HabitHistory history, Day day) async {
    final current = await future;
    if (current != null) {
      if (current.habitId == history.habit.id && current.day == day) return;
      // Le temps déjà passé sur l'autre habitude est enregistré.
      await finish();
    }
    await _save(
      RunningTimer(habitId: history.habit.id, day: day).resume(_now),
      history,
    );
  }

  Future<void> pause() async {
    final timer = await future;
    if (timer != null) await _save(timer.pause(_now), null);
  }

  Future<void> resume(HabitHistory history) async {
    final timer = await future;
    if (timer != null) await _save(timer.resume(_now), history);
  }

  /// Ajoute les minutes écoulées à l'habitude et arrête le minuteur.
  Future<double> finish() async {
    final timer = await future;
    if (timer == null) return 0;
    final elapsed = timer.elapsed(_now);
    var minutes = 0.0;
    if (elapsed >= _minimum) {
      minutes = (elapsed.inSeconds / 60 * 100).round() / 100;
      await ref
          .read(habitRepositoryProvider)
          .record(timer.habitId, timer.day, EntryKind.add, amount: minutes);
    }
    await discard();
    return minutes;
  }

  Future<void> discard() => _save(null, null);

  /// [running] : habitude dont la fin doit être annoncée.
  Future<void> _save(RunningTimer? timer, HabitHistory? running) async {
    state = AsyncData(timer);
    await ref
        .read(settingsRepositoryProvider)
        .write(_key, timer?.encode() ?? '');
    final reminders = ref.read(reminderServiceProvider);
    if (timer == null || running == null) {
      await reminders.cancelTimerEnd();
      return;
    }
    final left = remaining(running, timer, _now);
    if (left > Duration.zero) {
      await reminders.scheduleTimerEnd(_now.add(left), running.habit.name);
    }
  }
}

/// Temps restant avant la cible. Négatif une fois dépassée.
Duration remaining(HabitHistory history, RunningTimer timer, DateTime now) {
  final target = history.habit.ruleOn(timer.day).target;
  final minutes = target - history.entryOn(timer.day).value;
  return Duration(milliseconds: (minutes * 60000).round()) - timer.elapsed(now);
}
