import 'package:emploi_du_temps/presentation/animations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget enfant) =>
    MaterialApp(home: Scaffold(body: Center(child: enfant)));

void main() {
  group('ApparitionCascade', () {
    FadeTransition opaciteCascade(WidgetTester tester) =>
        tester.widget<FadeTransition>(
          find.descendant(
            of: find.byType(ApparitionCascade),
            matching: find.byType(FadeTransition),
          ),
        );

    testWidgets('fait apparaître le contenu en fondu', (tester) async {
      await tester.pumpWidget(
        _app(const ApparitionCascade(index: 0, child: Text('séance'))),
      );
      expect(opaciteCascade(tester).opacity.value, 0);

      await tester.pumpAndSettle();
      expect(opaciteCascade(tester).opacity.value, 1);
    });

    testWidgets('décale les éléments : le rang 3 démarre après 135 ms', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const ApparitionCascade(index: 3, child: Text('séance'))),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(opaciteCascade(tester).opacity.value, 0);

      await tester.pumpAndSettle();
      expect(opaciteCascade(tester).opacity.value, 1);
    });
  });

  testWidgets('EffetAppui rétrécit pendant l’appui puis revient', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const EffetAppui(child: SizedBox(width: 80, height: 40))),
    );
    double echelle() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(echelle(), 1);

    final geste = await tester.startGesture(
      tester.getCenter(find.byType(EffetAppui)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(echelle(), 0.98);

    await geste.up();
    await tester.pump(const Duration(milliseconds: 150));
    expect(echelle(), 1);
  });

  testWidgets('FlashChangement n’illumine qu’au changement de valeur', (
    tester,
  ) async {
    Widget construire(String valeur) => _app(
      FlashChangement(valeur: valeur, child: const SizedBox(width: 80)),
    );
    double intensite() => tester
        .widget<ColoredBox>(
          find.descendant(
            of: find.byType(FlashChangement),
            matching: find.byType(ColoredBox),
          ),
        )
        .color
        .a;

    await tester.pumpWidget(construire('Amphi A'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(intensite(), 0);

    await tester.pumpWidget(construire('Amphi B'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(intensite(), greaterThan(0));

    await tester.pumpAndSettle();
    expect(intensite(), 0);
  });

  testWidgets('RebondBadge grossit puis revient à sa taille normale', (
    tester,
  ) async {
    Widget construire(int valeur) => _app(
      RebondBadge(valeur: valeur, child: const SizedBox(width: 20, height: 20)),
    );
    double echelle() => tester
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(RebondBadge),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;

    await tester.pumpWidget(construire(0));
    expect(echelle(), 1);

    await tester.pumpWidget(construire(1));
    await tester.pump(const Duration(milliseconds: 150));
    expect(echelle(), greaterThan(1));

    await tester.pumpAndSettle();
    expect(echelle(), 1);
  });

  testWidgets('SqueletteChargement affiche le nombre de cartes demandé', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SqueletteChargement(nombre: 3)));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey('squelette-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('squelette-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('squelette-3')), findsNothing);
  });

  testWidgets('HeroSeance ne crée un héros que si la séance a un identifiant', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const HeroSeance(seanceId: null, child: Text('CM'))),
    );
    expect(find.byType(Hero), findsNothing);

    await tester.pumpWidget(
      _app(const HeroSeance(seanceId: 7, child: Text('CM'))),
    );
    expect(find.byType(Hero), findsOneWidget);
  });
}
