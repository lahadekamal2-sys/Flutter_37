import 'package:emploi_du_temps/presentation/ump_splash_animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('la séquence complète se termine avant le délai de secours', (
    tester,
  ) async {
    var terminee = false;
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () => terminee = true)),
    );

    await tester.pump(const Duration(milliseconds: 1700));
    expect(terminee, isTrue);
  });

  testWidgets('affiche FSO sans sous-titre ni barre bleue', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () {})),
    );

    expect(find.text('F'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    expect(find.text('O'), findsOneWidget);
    expect(find.text('U'), findsNothing);
    expect(find.text('M'), findsNothing);
    expect(find.text('P'), findsNothing);
    expect(find.textContaining('Faculté des Sciences'), findsNothing);
  });

  testWidgets('le chapeau complet monte et rebondit dès le démarrage', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () {})),
    );

    final chapeau = find.byKey(const ValueKey('splash-graduation-cap'));
    final peinture = tester.widget<CustomPaint>(chapeau);
    expect(peinture.size, const Size.square(144));
    final debut = tester.getCenter(chapeau);

    await tester.pump(const Duration(milliseconds: 350));
    final mouvement = tester.getCenter(chapeau);
    expect(mouvement.dy, lessThan(debut.dy));
  });

  testWidgets('un toucher permet de passer immédiatement le splash', (
    tester,
  ) async {
    var terminee = false;
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () => terminee = true)),
    );

    await tester.tapAt(const Offset(10, 10));
    expect(terminee, isTrue);
  });
}
