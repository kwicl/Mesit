import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/feedback_kind.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/habit_history.dart';
import 'package:mesit/domain/photo_library.dart';
import 'package:mesit/domain/reminder_plan.dart';
import 'package:mesit/domain/running_timer.dart';

import 'helpers.dart';

void main() {
  HabitHistory withReminders(
    Map<int, DayEntry> entries,
    List<int> minutes, {
    HabitRule? habitRule,
  }) {
    final base = history(entries, rules: [habitRule ?? rule()]);
    final habit = base.habit;
    return HabitHistory(
      Habit(
        id: habit.id,
        name: habit.name,
        photoKey: habit.photoKey,
        category: habit.category,
        accentColor: habit.accentColor,
        type: habit.type,
        startDay: habit.startDay,
        rules: habit.rules,
        reminders: minutes,
      ),
      base.entries,
    );
  }

  group('rappels', () {
    final now = DateTime(2026, 3, 2, 9);

    test('heures à venir, sans les jours atteints ou en repos', () {
      final plan = planReminders(
        [
          withReminders(
            {
              ...done([1]),
              2: rest,
            },
            [8 * 60, 20 * 60],
          ),
        ],
        now,
        days: 4,
      );
      expect(plan.map((r) => r.at), [
        DateTime(2026, 3, 2, 20),
        DateTime(2026, 3, 5, 8),
        DateTime(2026, 3, 5, 20),
      ]);
    });

    test('un quota hebdomadaire rempli ne sonne plus', () {
      final plan = planReminders(
        [
          withReminders(done([0]), [
            20 * 60,
          ], habitRule: rule(frequency: FrequencyType.timesPerWeek, times: 1)),
        ],
        now,
        days: 8,
      );
      expect(plan.map((r) => r.at), [DateTime(2026, 3, 9, 20)]);
    });

    test('la limite garde les plus proches', () {
      final plan = planReminders(
        [
          withReminders({}, [600]),
          withReminders({}, [660]),
        ],
        now,
        limit: 3,
      );
      expect(plan.map((r) => r.at), [
        DateTime(2026, 3, 2, 10),
        DateTime(2026, 3, 2, 11),
        DateTime(2026, 3, 3, 10),
      ]);
    });
  });

  group('minuteur', () {
    final start = DateTime.utc(2026, 3, 2, 9);

    test('continue après fermeture et ignore les pauses', () {
      var timer = RunningTimer(habitId: 'h', day: monday).resume(start);
      timer = RunningTimer.decode(timer.encode());
      final later = start.add(const Duration(minutes: 5));
      expect(timer.elapsed(later), const Duration(minutes: 5));
      timer = RunningTimer.decode(timer.pause(later).encode());
      final muchLater = later.add(const Duration(hours: 1));
      expect(timer.elapsed(muchLater), const Duration(minutes: 5));
      timer = timer.resume(muchLater);
      expect(
        timer.elapsed(muchLater.add(const Duration(minutes: 1))),
        const Duration(minutes: 6),
      );
    });

    test('une horloge qui recule ne retire pas de temps', () {
      final timer = RunningTimer(habitId: 'h', day: monday).resume(start);
      expect(
        timer.elapsed(start.subtract(const Duration(hours: 1))),
        Duration.zero,
      );
    });
  });

  test('photo suggérée par le nom', () {
    expect(suggestPhoto('Aller à la GYM'), 'gym');
    expect(suggestPhoto('Musculation'), 'gym');
    expect(suggestPhoto('Méditer 10 min'), 'meditation');
    expect(suggestPhoto('Boire de l’eau'), 'water');
    expect(suggestPhoto('Dormir tôt'), 'sleep');
    expect(suggestPhoto('Lire'), 'reading');
    expect(suggestPhoto('Boire un thé'), 'water');
    expect(suggestPhoto('Thème astral'), isNull);
    expect(suggestPhoto(''), isNull);
    final keys = photoLibrary.map((p) => p.key);
    expect(keys.toSet(), hasLength(photoLibrary.length));
    expect(keys, contains(defaultPhotoKey));
    for (final key in keys) {
      expect(File('assets/photos/$key.jpg').existsSync(), isTrue, reason: key);
    }
  });

  test('chaque saisie a le bon retour sonore', () {
    final counter = [rule(target: 2)];
    final base = history({}, rules: counter);
    FeedbackKind kind(HabitHistory before, double value) => feedbackFor(
      before,
      before.withEntry(monday, DayEntry(value: value)),
      monday,
      monday,
    );
    expect(kind(base, 1), FeedbackKind.increment);
    expect(kind(base, 2), FeedbackKind.validate);
    final full = history(const {0: DayEntry(value: 2)}, rules: counter);
    expect(kind(full, 0), FeedbackKind.undo);

    final streak = history(done([0, 1]));
    final day = monday.addDays(2);
    expect(
      feedbackFor(
        streak,
        streak.withEntry(day, const DayEntry(value: 1)),
        day,
        day,
      ),
      FeedbackKind.record,
    );
  });
}
