import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:emploi_du_temps/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Les alertes sont accessibles depuis l’espace étudiant', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    final continueButton = find.text('CONTINUER');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alertes').last);
    await tester.pumpAndSettle();

    expect(find.text('Aucune notification'), findsOneWidget);
  });
}
