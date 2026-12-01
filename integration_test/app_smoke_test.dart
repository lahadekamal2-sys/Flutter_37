import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:emploi_du_temps/main.dart' as app;

const _adminCode = String.fromEnvironment('ADMIN_CODE');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('L’application ouvre la sélection puis le planning', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();

    expect(find.text('Emploi du Temps'), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);

    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue'), findsOneWidget);

    expect(
      _adminCode,
      isNotEmpty,
      reason: 'Lancez le test avec --dart-define-from-file=.env.',
    );
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accès administrateur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.bySemanticsLabel('Code d’accès'), _adminCode);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('Nouvelle séance'), findsOneWidget);
  });
}
