import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesit/app/app.dart';
import 'package:mesit/app/sync_controller.dart';

import '../support/app.dart';
import '../support/fake_cloud.dart';

void main() {
  setUpAll(loadFonts);

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte'));
    await tester.pumpAndSettle();
  }

  testWidgets('connexion, envoi automatique, déconnexion', (tester) async {
    final cloud = FakeCloud();
    final app = await pumpApp(tester, const Size(375, 812), cloud: cloud);
    await open(tester);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Entre ton adresse'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'moi@exemple.test');
    await tester.enterText(find.byType(TextField).last, 'faux');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('incorrect'), findsOneWidget);
    await expectLater(
      find.byType(MesitApp),
      matchesGoldenFile('goldens/account_375.png'),
    );

    await tester.enterText(find.byType(TextField).last, FakeCloud.password);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('À jour'), findsOneWidget);
    expect(cloud.tables['habits'], isNotEmpty);

    final sent = cloud.tables['entries']!.length;
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Saisie rapide'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('+1 : Boire de l’eau').last);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(cloud.tables['entries']!.length, sent + 1);

    await cloud.signOut();
    await tester.pumpAndSettle();
    expect(app.container.read(syncProvider), SyncStatus.signedOut);
    await closeApp(tester);
  });

  testWidgets('hors ligne, puis reprise automatique', (tester) async {
    final cloud = FakeCloud(userId: 'moi')..offline = true;
    final app = await pumpApp(tester, const Size(430, 932), cloud: cloud);
    expect(app.container.read(syncProvider), SyncStatus.offline);
    cloud.offline = false;
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(app.container.read(syncProvider), SyncStatus.upToDate);
    await closeApp(tester);
  });
}
