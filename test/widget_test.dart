import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/data/donnees_exemple_planning.dart';
import 'package:emploi_du_temps/main.dart';
import 'package:emploi_du_temps/models/seance.dart';
import 'package:emploi_du_temps/presentation/admin_screen.dart';
import 'package:emploi_du_temps/presentation/grille_hebdo_widget.dart';

void main() {
  test('Le modèle de séance se sérialise pour SQLite', () {
    final date = DateTime.utc(2026, 11, 30);
    final seance = Seance(
      id: 12,
      filiere: 'IA',
      semestre: 'S5',
      groupe: 'G1',
      type: 'TP',
      matiere: 'Développement mobile',
      enseignant: 'Professeur',
      horaire: '08:00 - 12:00',
      salle: 'Salle 2',
      ancienneSalle: 'Salle 1',
      jour: 0,
      date: date,
    );

    expect(Seance.fromMap(seance.toMap()).toMap(), seance.toMap());
  });

  testWidgets('Affiche l’écran de sélection au démarrage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    expect(find.text('Emploi du Temps'), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
    expect(find.text('CONTINUER'), findsOneWidget);
    expect(
      find.text('Options de démonstration — données fictives.'),
      findsNothing,
    );
  });

  test('Contient les TP de démonstration séparés par groupe', () {
    final seanceG1 = DonneesExemplePlanning.seancesParGroupe['G1']![4]!.single;
    final seanceG4 = DonneesExemplePlanning.seancesParGroupe['G4']![2]!.single;

    expect(DonneesExemplePlanning.filiere, 'IA — Intelligence artificielle');
    expect(seanceG1.type, 'TP');
    expect(seanceG1.horaire, '08:00 - 12:00');
    expect(seanceG1.enseignant, 'Pr. Serraj');
    expect(seanceG4.horaire, '16:00 - 18:00');
    expect(seanceG4.enseignant, 'Pr. Serrhini');
    expect(DonneesExemplePlanning.filieresEtGroupes.length, greaterThan(1));
    expect(
      DonneesExemplePlanning.seancesPour(
        filiere: 'GI — Génie informatique',
        semestre: 'S3',
        groupe: 'G3',
      )[3]!.single.matiere,
      'Applications Web',
    );
  });

  test('Charge les cours importés avec les groupes et le samedi', () {
    final coursBiologie = DonneesExemplePlanning.seancesPour(
      filiere: 'BG-B-LBS(S)+ LEE (S5)',
      semestre: 'S5',
      groupe: 'A',
    );
    final coursSectionC = DonneesExemplePlanning.seancesPour(
      filiere: 'BG-Biologie-Géologie',
      semestre: 'S1',
      groupe: 'C',
    );

    expect(
      DonneesExemplePlanning.filieresEtGroupes['BG-B-LBS(S)+ LEE (S5)']!['S5'],
      containsAll(['A', 'B']),
    );
    expect(
      DonneesExemplePlanning.filieresEtGroupes['BG-Biologie-Géologie']!['S1'],
      contains('C'),
    );
    expect(
      coursBiologie[5]!.singleWhere(
        (seance) => seance.horaire == '08:00 - 10:00',
      ).matiere,
      'Langue étrangère Anglais',
    );
    expect(
      coursBiologie[0]!.any((seance) => seance.matiere == 'Immunologie'),
      isFalse,
    );
    expect(
      coursBiologie[5]!
          .singleWhere((seance) => seance.horaire == '08:00 - 10:00')
          .enseignant,
      'À définir',
    );
    expect(
      coursBiologie[1]!.any(
        (seance) =>
            seance.type == 'TD' && seance.matiere.startsWith('TD fictif'),
      ),
      isTrue,
    );
    expect(
      coursBiologie[3]!.any(
        (seance) =>
            seance.type == 'TP' && seance.matiere.startsWith('TP fictif'),
      ),
      isTrue,
    );
    expect(
      coursSectionC[0]!
          .singleWhere((seance) => seance.horaire == '10:00 - 12:00')
          .matiere,
      'Géologie générale',
    );
  });

  testWidgets('La grille affiche le samedi et les horaires importés', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GrilleHebdoWidget(
            seancesParJour: {
              5: [
                Seance(
                  type: 'Cours',
                  horaire: '09:00 - 10:00',
                  matiere: 'Cours du samedi',
                  enseignant: 'A definir',
                  salle: 'Amphi A',
                ),
              ],
            },
            onSeanceTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Samedi'), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(find.text('Cours du samedi'), findsOneWidget);
  });

  testWidgets('Les semestres et groupes suivent la filière choisie', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());

    final menus = find.byType(DropdownButtonFormField<String>);
    await tester.tap(menus.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GI — Génie informatique').last);
    await tester.pumpAndSettle();

    await tester.tap(menus.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('S3').last);
    await tester.pumpAndSettle();

    await tester.tap(menus.at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('G3').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(find.text('GI — Génie informatique · S3 · G3'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Applications Web'), findsOneWidget);
  });

  testWidgets('Ouvre le planning étudiant en lecture seule', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Accueil')),
      findsOneWidget,
    );
    expect(
      find.text('IA — Intelligence artificielle · S5 · G1'),
      findsOneWidget,
    );
    expect(find.text('Filtrer les séances'), findsOneWidget);
    expect(
      find.text(
        'Planning fictif de démonstration. Les données officielles seront chargées par le back-end.',
      ),
      findsNothing,
    );
    expect(find.byTooltip('Ajouter une séance'), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.text('Planning'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('Les filtres d’accueil affichent les séances par type', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(find.text('Programmation orientée objet'), findsOneWidget);
    expect(find.text('Bases de données'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Cours'));
    await tester.pumpAndSettle();
    expect(find.text('Programmation orientée objet'), findsOneWidget);
    expect(find.text('Bases de données'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'TD'));
    await tester.pumpAndSettle();
    expect(find.text('Bases de données'), findsOneWidget);
    expect(find.text('Programmation orientée objet'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'TP'));
    await tester.pumpAndSettle();

    expect(find.text('Développement Mobile'), findsOneWidget);
    expect(find.text('Programmation orientée objet'), findsNothing);
    expect(find.text('Bases de données'), findsNothing);
  });

  testWidgets('Affiche le TP du groupe choisi dans la grille', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    expect(find.text('IA · S5 · G1'), findsOneWidget);
    expect(find.text('Développement Mobile'), findsOneWidget);
    expect(find.text('08:00 - 12:00'), findsOneWidget);
  });

  testWidgets('Affiche un état vide si la semaine n’a pas de séance', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GrilleHebdoWidget(
          seancesParJour: {},
          onSeanceTap: _ignorerSeance,
        ),
      ),
    );

    expect(find.text('Aucune séance cette semaine'), findsOneWidget);
  });

  testWidgets('Affiche le profil et ouvre ses paramètres', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Mon profil étudiant'), findsOneWidget);
    expect(find.text('IA — Intelligence artificielle'), findsOneWidget);
    expect(find.text('S5'), findsOneWidget);
    expect(find.text('G1'), findsOneWidget);

    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();

    expect(find.text('Mode sombre'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Accès administrateur'), findsOneWidget);
  });

  testWidgets('Le thème et les notifications peuvent être modifiés', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.byType(SwitchListTile).last);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(
      find.text('Notifications désactivées dans les paramètres'),
      findsOneWidget,
    );
  });

  testWidgets('L’accès administrateur demande le code temporaire', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accès administrateur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'TEST-ADMIN');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Administration'), findsOneWidget);
    expect(find.byTooltip('Modifier la séance'), findsWidgets);
  });

  testWidgets('Ouvre le centre de notifications', (WidgetTester tester) async {
    await tester.pumpWidget(const MonApp());
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Rappel de séance'), findsOneWidget);
  });

  testWidgets('L’administrateur peut ouvrir le formulaire de séance', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(seancesParJour: {}, onMiseAJour: () {}),
      ),
    );
    await tester.tap(find.text('Nouvelle séance'));
    await tester.pumpAndSettle();

    expect(find.text('Ajouter une séance'), findsOneWidget);
    expect(find.text('Enregistrer'), findsOneWidget);
  });

  testWidgets('Permet de modifier une séance et son jour', (
    WidgetTester tester,
  ) async {
    final seancesParJour = <int, List<Seance>>{
      0: [
        const Seance(
          type: 'CM',
          matiere: 'Algèbre',
          enseignant: 'Professeur',
          horaire: '08:30 - 10:30',
          salle: 'Salle 1',
        ),
      ],
    };
    var nombreDeMisesAJour = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(
          seancesParJour: seancesParJour,
          onMiseAJour: () => nombreDeMisesAJour++,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Modifier la séance'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier une séance'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mardi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Analyse');
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();

    expect(find.text('CM · Analyse'), findsOneWidget);
    expect(find.text('MARDI'), findsOneWidget);
    expect(seancesParJour.containsKey(0), isFalse);
    expect(seancesParJour[1]!.single.matiere, 'Analyse');
    expect(nombreDeMisesAJour, 1);
  });

  testWidgets('Met à jour le total après suppression d’une séance', (
    WidgetTester tester,
  ) async {
    final seancesParJour = <int, List<Seance>>{
      0: [
        const Seance(
          type: 'CM',
          matiere: 'Algèbre',
          enseignant: 'Professeur',
          horaire: '08:30 - 10:30',
          salle: 'Salle 1',
        ),
      ],
    };
    var nombreDeMisesAJour = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(
          seancesParJour: seancesParJour,
          onMiseAJour: () => nombreDeMisesAJour++,
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Supprimer la séance'));
    await tester.pumpAndSettle();

    expect(find.text('Supprimer la séance ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('0'), findsNWidgets(2));
    expect(nombreDeMisesAJour, 1);
  });
}

void _ignorerSeance(Seance seance) {}
