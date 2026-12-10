import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:emploi_du_temps/main.dart' as app;
import 'package:emploi_du_temps/presentation/planning_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('L’application ouvre la configuration puis l’espace étudiant', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);

    final continueButton = find.text('CONTINUER');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(find.byType(PlanningScreen), findsOneWidget);
  });
}
