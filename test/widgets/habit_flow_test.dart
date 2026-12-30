import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesit/app/app.dart';
import 'package:mesit/app/preferences.dart';
import 'package:mesit/app/providers.dart';
import 'package:mesit/app/router.dart';
import 'package:mesit/app/timer_controller.dart';
import 'package:mesit/domain/habit.dart';

import '../support/app.dart';

void main() {
  setUpAll(loadFonts);

  Future<void> go(WidgetTester tester, TestApp app, String route) async {
    app.container.read(routerProvider).push(route).ignore();
    await tester.pumpAndSettle();
  }

  testWidgets('première habitude : nom, suivi, création', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1600), seed: false);
    await tester.tap(find.text('Créer une habitude'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer l’habitude'));
    await tester.pumpAndSettle();
    expect(find.text('Donne un nom à l’habitude'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Aller à la gym');
    await tester.tap(find.text('Compteur'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sport'));
    await tester.tap(find.text('X fois par semaine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer l’habitude'));
    await tester.pumpAndSettle();

    final habit = app.container
        .read(historiesProvider)
        .requireValue
        .single
        .habit;
    expect(habit.name, 'Aller à la gym');
    expect(habit.photoKey, 'gym');
    expect(habit.category, 'Sport');
    expect(habit.type, TrackingType.counter);
    expect(habit.rules.single.target, 8);
    expect(habit.rules.single.timesPerWeek, 3);
    expect(find.text('Aller à la gym'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('ajouter une habitude depuis le haut et la saisie rapide', (
    tester,
  ) async {
    final app = await pumpApp(tester, const Size(375, 812));
    Future<void> create(String name) async {
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, name);
      await tester.tap(find.text('Créer l’habitude'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Nouvelle habitude'));
    await create('Yoga');
    await tester.tap(find.byTooltip('Saisie rapide'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Nouvelle habitude'));
    await create('Guitare');
    final names = app.container
        .read(historiesProvider)
        .requireValue
        .map((h) => h.habit.name);
    expect(names, containsAll(['Yoga', 'Guitare']));
    expect(find.text('Saisie rapide'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('page ouverte par son adresse : retour et enregistrement', (
    tester,
  ) async {
    final app = await pumpApp(tester, const Size(430, 1600));
    final router = app.container.read(routerProvider);
    int count() => app.container.read(historiesProvider).requireValue.length;
    final before = count();

    router.go(Routes.editHabit('reading'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Lire le soir');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(count(), before);
    expect(find.text('Lire le soir'), findsOneWidget);

    for (final route in [
      Routes.newHabit,
      Routes.habit('gym'),
      Routes.session('gym'),
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('À faire maintenant'), findsOneWidget);
    }

    router.go(Routes.editHabit('inconnue'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('modifier la cible garde les jours passés', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1600));
    final today = app.container.read(todayProvider);
    final past = today.addDays(-3);
    final before = app.container.read(habitProvider('reading'))!;
    await go(tester, app, Routes.editHabit('reading'));
    await tester.enterText(find.byType(TextField).at(1), '40');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final after = app.container.read(habitProvider('reading'))!;
    expect(after.habit.ruleOn(today).target, 40);
    expect(after.progressOn(past), before.progressOn(past));
    await closeApp(tester);
  });

  testWidgets('détail : valeur précise, erreur et repos', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1800));
    final today = app.container.read(todayProvider);
    await go(tester, app, Routes.habit('reading'));
    await loadImages(tester);
    await expectLater(
      find.byType(MesitApp),
      matchesGoldenFile('goldens/detail_430.png'),
    );
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Entre un nombre'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '12,5');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(
      app.container.read(habitProvider('reading'))!.entryOn(today).value,
      12.5,
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(
      app.container.read(habitProvider('reading'))!.entryOn(today).isRest,
      isTrue,
    );
    await closeApp(tester);
  });

  testWidgets('supprimer demande confirmation', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1600));
    await go(tester, app, Routes.habit('gym'));
    Future<void> choose(String answer) async {
      await tester.tap(find.byTooltip('Plus d’actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(answer).last);
      await tester.pumpAndSettle();
    }

    await choose('Garder');
    expect(app.container.read(habitProvider('gym')), isNotNull);
    await choose('Supprimer');
    expect(app.container.read(habitProvider('gym')), isNull);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('le minuteur enregistre le temps, pause comprise', (
    tester,
  ) async {
    var now = defaultNow;
    final app = await pumpApp(tester, const Size(430, 932), clock: () => now);
    Future<void> pass(Duration duration) async {
      now = now.add(duration);
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tester.tap(find.text('Lancer le minuteur'));
    await tester.pumpAndSettle();
    expect(find.text('10:00'), findsOneWidget);
    expect(app.reminders.timerEnd, now.add(const Duration(minutes: 10)));
    await pass(const Duration(minutes: 4));
    expect(find.text('06:00'), findsOneWidget);
    await loadImages(tester);
    await expectLater(
      find.byType(MesitApp),
      matchesGoldenFile('goldens/session_430.png'),
    );

    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(app.reminders.timerEnd, isNull);
    await pass(const Duration(minutes: 30));
    expect(find.text('06:00'), findsOneWidget);

    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    await pass(const Duration(minutes: 6, seconds: 30));
    expect(find.text('+00:30'), findsOneWidget);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    final meditation = app.container.read(habitProvider('meditation'))!;
    expect(meditation.entryOn(app.container.read(todayProvider)).value, 10.5);
    expect(app.container.read(timerProvider).value, isNull);
    await closeApp(tester);
  });

  testWidgets('les réglages sont gardés', (tester) async {
    final app = await pumpApp(tester, const Size(430, 932));
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(app.container.read(preferencesProvider).sounds, isFalse);
    expect(
      await app.container.read(settingsRepositoryProvider).read('sounds'),
      'false',
    );
    await closeApp(tester);
  });

  testWidgets('créateur et gestion : rendu et texte agrandi', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1400));
    await go(tester, app, Routes.editHabit('water'));
    await loadImages(tester);
    await expectLater(
      find.byType(MesitApp),
      matchesGoldenFile('goldens/editor_430.png'),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    for (final route in [
      Routes.manageHabits,
      Routes.habit('gym'),
      Routes.habit('water'),
      Routes.habit('meditation'),
    ]) {
      await go(tester, app, route);
    }
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
