import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:emploi_du_temps/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('La permission active les notifications locales', (tester) async {
    await app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();

    final notifications = find.byKey(const ValueKey('notifications-setting'));
    if (!tester.widget<SwitchListTile>(notifications).value) {
      await tester.tap(notifications);
      await tester.pumpAndSettle();
      for (
        var attempt = 0;
        attempt < 60 && !tester.widget<SwitchListTile>(notifications).value;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await tester.pump();
      }
    }
    expect(tester.widget<SwitchListTile>(notifications).value, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accueil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tester'));
    await tester.pumpAndSettle();
    for (
      var attempt = 0;
      attempt < 60 &&
          find.text('Notification de test envoyée').evaluate().isEmpty;
      attempt++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      await tester.pump();
    }

    expect(find.text('Notification de test envoyée'), findsOneWidget);
  });
}
