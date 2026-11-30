import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/main.dart';

void main() {
  testWidgets('Affiche l’écran de sélection au démarrage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    expect(find.text('Emploi du Temps'), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
    expect(find.text('CONTINUER'), findsOneWidget);
  });
}
