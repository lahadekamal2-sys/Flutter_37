import 'package:emploi_du_temps/presentation/ump_splash_animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _opaciteDe(WidgetTester tester, String lettre) {
  final opacite = find.ancestor(
    of: find.text(lettre),
    matching: find.byType(Opacity),
  );
  return tester.widget<Opacity>(opacite.first).opacity;
}

void main() {
  testWidgets('la séquence se termine à 1 050 ms, avant le minuteur de secours', (
    tester,
  ) async {
    var terminee = false;
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () => terminee = true)),
    );

    await tester.pump(const Duration(milliseconds: 1000));
    expect(terminee, isFalse);

    await tester.pump(const Duration(milliseconds: 100));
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
    expect(peinture.size, const Size(104, 87));
    final debut = tester.getCenter(chapeau);

    await tester.pump(const Duration(milliseconds: 350));
    final mouvement = tester.getCenter(chapeau);
    expect(mouvement.dy, lessThan(debut.dy));
  });

  testWidgets('les lettres F, S, O apparaissent en cascade', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () {})),
    );
    expect(_opaciteDe(tester, 'F'), 0);

    // À 300 ms : F (dès 210 ms) est en cours, O (dès 326 ms) n'a pas démarré.
    await tester.pump(const Duration(milliseconds: 300));
    expect(_opaciteDe(tester, 'F'), greaterThan(0));
    expect(_opaciteDe(tester, 'O'), 0);

    // Après 536 ms, les trois lettres sont entièrement visibles.
    await tester.pump(const Duration(milliseconds: 300));
    expect(_opaciteDe(tester, 'F'), 1);
    expect(_opaciteDe(tester, 'S'), 1);
    expect(_opaciteDe(tester, 'O'), 1);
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
