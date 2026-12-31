import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesit/app/app.dart';
import 'package:mesit/app/preferences.dart';
import 'package:mesit/app/providers.dart';
import 'package:mesit/data/database.dart';
import 'package:mesit/data/habit_repository.dart';
import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/feedback_kind.dart';
import 'package:mesit/domain/reminder_plan.dart';
import 'package:mesit/app/sync_controller.dart';
import 'package:mesit/services/cloud.dart';
import 'package:mesit/services/feedback_service.dart';
import 'package:mesit/services/reminder_service.dart';

import 'sample_data.dart';

class FakeFeedback extends FeedbackService {
  FakeFeedback() : super(() => const Preferences());

  final played = <FeedbackKind>[];

  @override
  Future<void> play(FeedbackKind kind) async => played.add(kind);
}

class FakeReminders extends ReminderService {
  List<PlannedReminder> planned = const [];
  DateTime? timerEnd;

  @override
  Future<void> sync(List<PlannedReminder> reminders) async =>
      planned = reminders;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleTimerEnd(DateTime at, String habitName) async =>
      timerEnd = at;

  @override
  Future<void> cancelTimerEnd() async => timerEnd = null;
}

class TestApp {
  TestApp(this.container, this.feedback, this.reminders);

  final ProviderContainer container;
  final FakeFeedback feedback;
  final FakeReminders reminders;
}

Future<void> loadFonts() async {
  for (final (family, asset) in const [
    ('Manrope', 'assets/fonts/Manrope.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

final defaultNow = DateTime(2026, 3, 5, 10);

Future<TestApp> pumpApp(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
  DateTime Function()? clock,
  bool seed = true,
  Cloud? cloud,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final now = clock ?? () => defaultNow;
  final db = AppDatabase(NativeDatabase.memory());
  if (seed) await seedSampleData(HabitRepository(db), Day.of(now()));
  final feedback = FakeFeedback();
  final reminders = FakeReminders();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(now),
        feedbackServiceProvider.overrideWithValue(feedback),
        reminderServiceProvider.overrideWithValue(reminders),
        cloudProvider.overrideWithValue(cloud),
      ],
      child: const MesitApp(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(db.close);
  return TestApp(
    ProviderScope.containerOf(tester.element(find.byType(MesitApp))),
    feedback,
    reminders,
  );
}

/// Décode les photos, que les tests ne chargent pas d'eux-mêmes.
Future<void> loadImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage(
        (element.widget as Image).image,
        element,
        onError: (_, _) {},
      );
    }
  });
  await tester.pumpAndSettle();
}

/// Ferme l'app pour arrêter ses minuteries avant la fin du test.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}
