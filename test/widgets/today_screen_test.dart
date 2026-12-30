import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesit/app/app.dart';
import 'package:mesit/app/providers.dart';
import 'package:mesit/domain/feedback_kind.dart';

import '../support/app.dart';

void main() {
  setUpAll(loadFonts);

  for (final (width, height) in [
    (375.0, 812.0),
    (430.0, 932.0),
    (1440.0, 900.0),
  ]) {
    testWidgets('rendu à ${width.toInt()} px', (tester) async {
      await pumpApp(tester, Size(width, height));
      await loadImages(tester);
      expect(find.text('À faire maintenant'), findsOneWidget);
      expect(find.text('Mesit'), width > 900 ? findsOneWidget : findsNothing);
      await expectLater(
        find.byType(MesitApp),
        matchesGoldenFile('goldens/today_${width.toInt()}.png'),
      );
      await closeApp(tester);
    });
  }

  testWidgets('aucun débordement avec un texte agrandi', (tester) async {
    await pumpApp(tester, const Size(375, 812), textScale: 1.6);
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('un seul appui valide, Rétablir annule', (tester) async {
    final app = await pumpApp(tester, const Size(430, 1800));
    final today = app.container.read(todayProvider);
    bool isDone() =>
        app.container.read(habitProvider('reading'))!.isDone(today);

    expect(isDone(), isFalse);
    await tester.tap(find.byTooltip('Valider : Lecture'));
    await tester.pumpAndSettle();
    expect(isDone(), isTrue);
    await tester.tap(find.text('Rétablir'));
    await tester.pumpAndSettle();
    expect(isDone(), isFalse);
    expect(app.feedback.played.last, FeedbackKind.undo);
    await closeApp(tester);
  });

  testWidgets('la saisie rapide valide depuis le bouton central', (
    tester,
  ) async {
    final app = await pumpApp(tester, const Size(430, 932));
    await tester.tap(find.byTooltip('Saisie rapide'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('+1 : Boire de l’eau').last);
    await tester.pumpAndSettle();
    final water = app.container.read(habitProvider('water'))!;
    expect(water.entryOn(app.container.read(todayProvider)).value, 1);
    expect(app.feedback.played, [FeedbackKind.increment]);
    await closeApp(tester);
  });

  testWidgets('à minuit, l’app passe au jour suivant', (tester) async {
    var current = DateTime(2026, 3, 5, 23, 59, 58);
    await pumpApp(tester, const Size(430, 932), clock: () => current);
    expect(find.text('Jeudi 5 mars'), findsOneWidget);
    current = DateTime(2026, 3, 6, 0, 0, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Vendredi 6 mars'), findsOneWidget);
    await closeApp(tester);
  });
}
