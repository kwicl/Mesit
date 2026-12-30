import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesit/app/app.dart';
import 'package:mesit/app/providers.dart';
import 'package:mesit/domain/day.dart';

import '../support/app.dart';

void main() {
  setUpAll(loadFonts);

  Future<TestApp> open(WidgetTester tester, Size size, {double scale = 1}) =>
      pumpApp(tester, size, textScale: scale).then((app) async {
        await tester.tap(find.text('Suivi'));
        await tester.pumpAndSettle();
        return app;
      });

  for (final (width, height) in [
    (375.0, 1500.0),
    (430.0, 1500.0),
    (1440.0, 900.0),
  ]) {
    testWidgets('semaine, mois et année à ${width.toInt()} px', (tester) async {
      await open(tester, Size(width, height));
      for (final (label, file) in const [
        ('Semaine', 'week'),
        ('Mois', 'month'),
        ('Année', 'year'),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await loadImages(tester);
        await expectLater(
          find.byType(MesitApp),
          matchesGoldenFile('goldens/track_${file}_${width.toInt()}.png'),
        );
      }
      await closeApp(tester);
    });
  }

  testWidgets('aucun débordement avec un texte agrandi', (tester) async {
    await open(tester, const Size(375, 812), scale: 1.6);
    for (final label in ['Mois', 'Année']) {
      await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('le filtre garde une seule catégorie', (tester) async {
    await open(tester, const Size(430, 3000));
    expect(find.text('Musculation'), findsOneWidget);
    expect(find.text('Lecture'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sport'));
    await tester.pumpAndSettle();
    expect(find.text('Musculation'), findsOneWidget);
    expect(find.text('Lecture'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('toucher une case corrige un jour passé', (tester) async {
    final app = await open(tester, const Size(430, 3000));
    final monday = Day(2026, 3, 2);
    bool isDone() => app.container.read(habitProvider('sleep'))!.isDone(monday);
    final before = isDone();
    await tester.tap(
      find.bySemanticsLabel(RegExp('Dormir avant 23 h, lundi 2 mars')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(before ? 'Décocher' : 'Cocher'));
    await tester.pumpAndSettle();
    expect(isDone(), !before);
    await closeApp(tester);
  });
}
