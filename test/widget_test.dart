import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/main.dart';

void main() {
  testWidgets('Affiche le titre de base', (WidgetTester tester) async {
    await tester.pumpWidget(const MonApp());
    expect(find.text('Emploi du Temps - FSO'), findsOneWidget);
  });

  testWidgets('Affiche les cours du lundi', (WidgetTester tester) async {
    await tester.pumpWidget(const MonApp());
    expect(find.text('Programmation'), findsOneWidget);
    expect(find.text('Bases de données'), findsOneWidget);
  });
}
