import 'dart:convert';

import 'day.dart';

/// Minuteur en cours. Seuls des instants sont gardés : le temps continue de
/// compter si l'app est fermée.
class RunningTimer {
  const RunningTimer({
    required this.habitId,
    required this.day,
    this.accumulated = Duration.zero,
    this.startedAt,
  });

  factory RunningTimer.decode(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    final startedAt = json['startedAt'] as int?;
    return RunningTimer(
      habitId: json['habitId'] as String,
      day: Day.parse(json['day'] as String),
      accumulated: Duration(milliseconds: json['accumulated'] as int),
      startedAt: startedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(startedAt, isUtc: true),
    );
  }

  final String habitId;
  final Day day;
  final Duration accumulated;

  /// Null quand le minuteur est en pause.
  final DateTime? startedAt;

  bool get isPaused => startedAt == null;

  Duration elapsed(DateTime now) {
    final started = startedAt;
    if (started == null) return accumulated;
    final running = now.difference(started);
    return accumulated + (running.isNegative ? Duration.zero : running);
  }

  RunningTimer pause(DateTime now) =>
      RunningTimer(habitId: habitId, day: day, accumulated: elapsed(now));

  RunningTimer resume(DateTime now) => isPaused
      ? RunningTimer(
          habitId: habitId,
          day: day,
          accumulated: accumulated,
          startedAt: now.toUtc(),
        )
      : this;

  String encode() => jsonEncode({
    'habitId': habitId,
    'day': '$day',
    'accumulated': accumulated.inMilliseconds,
    'startedAt': startedAt?.millisecondsSinceEpoch,
  });
}
