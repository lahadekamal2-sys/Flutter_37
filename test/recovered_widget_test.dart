import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/data/admin_authorizer.dart';

import 'fixtures/cours_importes.dart';
import 'fixtures/donnees_exemple_planning.dart';
import 'fixtures/demo_planning_repository.dart';

import 'package:emploi_du_temps/data/planning_persistant_repository.dart';
import 'package:emploi_du_temps/data/shared_preferences_repository.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:emploi_du_temps/domain/regles/regles_rappels.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:emploi_du_temps/app_composition.dart';
import 'package:emploi_du_temps/presentation/providers/planning_provider.dart';
import 'package:emploi_du_temps/presentation/providers/rappels_provider.dart';
import 'package:emploi_du_temps/presentation/providers/reglages_provider.dart';
import 'package:emploi_du_temps/presentation/planning_screen.dart';
import 'package:emploi_du_temps/presentation/selection_screen.dart';
import 'package:emploi_du_temps/presentation/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:emploi_du_temps/presentation/grille_hebdo_widget.dart';
import 'package:emploi_du_temps/presentation/ump_splash_animation.dart';

/// Stockage en mémoire : les tests ne dépendent pas de SQLite.
class StockageMemoire implements StockagePlanning {
  final donnees = <String, PlanningParJour>{};
  final datesSynchronisation = <String, DateTime>{};

  @override
  Future<PlanningParJour?> lire(Selection selection) async {
    final enregistre = donnees[selection.cle];
    return enregistre == null ? null : copierPlanning(enregistre);
  }

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    donnees[selection.cle] = copierPlanning(planning);
  }

  @override
  Future<void> effacer(Selection selection) async {
    donnees.remove(selection.cle);
    datesSynchronisation.remove(selection.cle);
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async =>
      datesSynchronisation[selection.cle];

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {
    datesSynchronisation[selection.cle] = date;
  }
}

class NotificationsEspion implements ServiceNotifications {
  NotificationsEspion({this.disponible = true, this.permission = true});

  @override
  final bool disponible;
  final bool permission;
  final programmees = <int, DateTime>{};
  final affichees = <String>[];

  @override
  Future<bool> demanderPermission() async => permission;

  @override
  Future<void> afficher({
    required int id,
    required String titre,
    required String texte,
  }) async => affichees.add('$titre|$texte');

  @override
  Future<void> programmer({
    required int id,
    required String titre,
    required String texte,
    required DateTime quand,
  }) async => programmees[id] = quand;

  @override
  Future<void> annuler(int id) async => programmees.remove(id);

  @override
  Future<void> annulerTout() async => programmees.clear();
}

class EtatReseauDeTest implements EtatReseauRepository {
  const EtatReseauDeTest({this.disponible = true});

  final bool disponible;

  @override
  Stream<bool> get changements => const Stream<bool>.empty();

  @override
  Future<bool> get reseauDisponible async => disponible;
}

class EtatReseauControle implements EtatReseauRepository {
  EtatReseauControle(this._disponible);

  final _changements = StreamController<bool>.broadcast(sync: true);
  bool _disponible;

  @override
  Stream<bool> get changements => _changements.stream;

  @override
  Future<bool> get reseauDisponible async => _disponible;

  void definir(bool disponible) {
    _disponible = disponible;
    _changements.add(disponible);
  }

  Future<void> fermer() => _changements.close();
}

class SourcePlanningEspion implements SourcePlanning {
  int chargements = 0;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    chargements++;
    return {};
  }
}

class MonApp extends StatelessWidget {
  const MonApp({
    super.key,
    this.source,
    required this.stockage,
    required this.notifications,
    required this.adminAuthorizer,
    required this.etatReseau,
  });

  final SourcePlanning? source;
  final StockagePlanning stockage;
  final ServiceNotifications notifications;
  final AdminAuthorizer adminAuthorizer;
  final EtatReseauRepository etatReseau;

  @override
  Widget build(BuildContext context) {
    final preferences = const SharedPreferencesRepository();
    final sourcePlanning = source ?? const DemoPlanningSource();
    return FsoApplication(
      catalogue: const DemoPlanningSource(),
      planning: PlanningPersistantRepository(
        source: sourcePlanning,
        stockage: stockage,
      ),
      preferences: preferences,
      notifications: notifications,
      adminAuthorizer: adminAuthorizer,
      etatReseau: etatReseau,
      child: Consumer<ReglagesProvider>(
        builder: (context, reglages, _) => MaterialApp(
          title: 'Emploi du Temps FSO',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: switch (reglages.preferenceTheme) {
            ThemePreference.clair => ThemeMode.light,
            ThemePreference.sombre => ThemeMode.dark,
            ThemePreference.automatique => ThemeMode.system,
          },
          home: reglages.profilMemorise && reglages.selection != null
              ? const PlanningScreen()
              : const SelectionScreen(),
        ),
      ),
    );
  }
}

Widget _app({
  StockageMemoire? stockage,
  NotificationsEspion? notifications,
  SourcePlanning? source,
  EtatReseauRepository? etatReseau,
}) => MonApp(
  source: source,
  stockage: stockage ?? StockageMemoire(),
  notifications: notifications ?? NotificationsEspion(),
  adminAuthorizer: const LocalAdminAuthorizer('TEST-ADMIN'),
  etatReseau: etatReseau ?? const EtatReseauDeTest(),
);

Future<void> _ouvrirReglages(WidgetTester tester) async {
  await tester.tap(find.text('Réglages').last);
  await tester.pumpAndSettle();
}

Future<void> _ouvrirAccesAdmin(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Accès administrateur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Accès administrateur'));
  await tester.pumpAndSettle();
}

const _g1 = Selection(
  filiere: 'IA — Intelligence artificielle',
  semestre: 'S5',
  groupe: 'G1',
);

Seance _seance({
  String horaire = '08:00 - 10:00',
  String salle = 'Salle 1',
  String? ancienne,
  String matiere = 'Algèbre',
}) => Seance(
  type: 'CM',
  matiere: matiere,
  enseignant: 'Professeur',
  horaire: horaire,
  salle: salle,
  ancienneSalle: ancienne,
);

void main() {
  setUp(
    () =>
        SharedPreferences.setMockInitialValues({'notificationsActives': true}),
  );

  testWidgets('Le splash animé mène à la sélection existante', (
    WidgetTester tester,
  ) async {
    final stockage = StockageMemoire();
    const source = DemoPlanningSource();
    await tester.pumpWidget(
      FsoApplication(
        catalogue: source,
        planning: PlanningPersistantRepository(
          source: source,
          stockage: stockage,
        ),
        preferences: const SharedPreferencesRepository(),
        notifications: NotificationsEspion(),
        adminAuthorizer: const LocalAdminAuthorizer('TEST-ADMIN'),
        etatReseau: const EtatReseauDeTest(),
      ),
    );
    await tester.pump();

    expect(find.byType(UmpSplashAnimation), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump();

    expect(find.byType(SelectionScreen), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
  });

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

  testWidgets('Affiche la sélection centrée sans cadre', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Emploi du Temps'), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
    expect(find.text('CONTINUER'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(3));
    expect(find.byType(Card), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('selection-content'))).height,
      greaterThan(0),
    );
    expect(
      find.text('Options de démonstration — données fictives.'),
      findsNothing,
    );
  });

  test('Le libellé de filière ne répète pas semestre et groupe', () {
    expect(
      libelleFiliere('Informatique Appliquée (IA) - S5 - G1'),
      'Informatique Appliquée (IA)',
    );
    expect(libelleFiliere('BG-B-LBS(S)+ LEE (S5)'), 'BG-B-LBS(S)+ LEE');
  });

  test('Contient les TP de démonstration séparés par groupe', () {
    final seanceG1 = DonneesExemplePlanning.seancesParGroupe['G1']![4]!.single;
    final seanceG4 = DonneesExemplePlanning.seancesParGroupe['G4']![2]!.single;

    expect(DonneesExemplePlanning.filiere, 'IA — Intelligence artificielle');
    expect(seanceG1.type, 'TP');
    expect(seanceG1.horaire, '08:15 - 09:45');
    expect(seanceG1.enseignant, 'Pr. Serraj');
    expect(seanceG4.horaire, '16:00 - 17:30');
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

  test('Les séances de bêta durent une heure trente', () {
    final horairesImportes = CoursImportes.toutes.map((cours) => cours.horaire);
    final horairesDemo = DonneesExemplePlanning.seancesParGroupe.values
        .expand((planning) => planning.values)
        .expand((seances) => seances)
        .map((seance) => seance.horaire);

    for (final horaire in [...horairesImportes, ...horairesDemo]) {
      final intervalle = lireHoraire(horaire);
      expect(intervalle, isNotNull, reason: horaire);
      expect(intervalle!.fin - intervalle.debut, 90, reason: horaire);
    }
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
      coursBiologie[5]!
          .singleWhere((seance) => seance.horaire == '08:15 - 09:45')
          .matiere,
      'Langue étrangère Anglais',
    );
    expect(
      coursBiologie[0]!.any((seance) => seance.matiere == 'Immunologie'),
      isFalse,
    );
    expect(
      coursBiologie[5]!
          .singleWhere((seance) => seance.horaire == '08:15 - 09:45')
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
          .singleWhere((seance) => seance.horaire == '10:00 - 11:30')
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
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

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

    expect(find.text('Lundi · GI · S3 · G3'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Applications Web'), findsOneWidget);
  });

  testWidgets('Ouvre le planning étudiant en lecture seule', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(
      find.image(const AssetImage('assets/campus/campus-esplanade.jpg')),
      findsNothing,
    );
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.byIcon(Icons.waving_hand_outlined), findsOneWidget);
    expect(find.text('Lundi · IA · S5 · G1'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('Bienvenue'), matching: find.byType(Card)),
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

  testWidgets('Le planning propose une synchronisation manuelle et par geste', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Synchroniser'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(
      find.text('En ligne · aucune synchronisation enregistrée'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Synchroniser'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Synchroniser'), findsOneWidget);
  });

  testWidgets('Resynchronise automatiquement au retour du réseau', (
    WidgetTester tester,
  ) async {
    final reseau = EtatReseauControle(false);
    addTearDown(reseau.fermer);
    final source = SourcePlanningEspion();

    await tester.pumpWidget(_app(source: source, etatReseau: reseau));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    expect(source.chargements, 1);

    reseau.definir(true);
    await tester.pumpAndSettle();

    expect(source.chargements, 2);
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('En ligne'), findsOneWidget);
  });

  testWidgets('Les filtres d’accueil affichent les séances par type', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    expect(
      find.image(const AssetImage('assets/campus/campus-esplanade.jpg')),
      findsOneWidget,
    );
    int nombreSeances() => int.parse(
      tester
          .widget<Text>(find.byKey(const ValueKey('home-session-count')))
          .data!
          .split(' ')
          .first,
    );

    final toutes = nombreSeances();
    expect(toutes, greaterThan(1));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Cours'));
    await tester.pumpAndSettle();
    final cours = nombreSeances();
    expect(cours, greaterThan(0));
    expect(cours, lessThan(toutes));

    await tester.tap(find.widgetWithText(ChoiceChip, 'TD'));
    await tester.pumpAndSettle();
    final td = nombreSeances();
    expect(td, greaterThan(0));
    expect(td, lessThan(toutes));

    await tester.tap(find.widgetWithText(ChoiceChip, 'TP'));
    await tester.pumpAndSettle();

    final tp = nombreSeances();
    expect(tp, greaterThan(0));
    expect(tp, lessThan(toutes));
  });

  testWidgets('Affiche le TP du groupe choisi dans la grille', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();

    expect(find.text('IA · S5 · G1'), findsOneWidget);
    expect(find.text('Développement Mobile'), findsOneWidget);
    expect(find.text('08:15 - 09:45'), findsOneWidget);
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
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Mon profil étudiant'), findsOneWidget);
    expect(find.text('IA — Intelligence artificielle'), findsOneWidget);
    expect(find.text('S5'), findsOneWidget);
    expect(find.text('G1'), findsOneWidget);

    await _ouvrirReglages(tester);

    expect(find.text('Apparence et thème'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Accès administrateur'), findsOneWidget);
  });

  testWidgets('Le thème et les notifications peuvent être modifiés', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await _ouvrirReglages(tester);

    await tester.tap(find.byKey(const ValueKey('theme-preference-setting')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clair').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.byType(SwitchListTile).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(
      find.text('Les notifications sont désactivées dans les paramètres.'),
      findsOneWidget,
    );
    expect(find.text('Historique'), findsOneWidget);
    expect(find.text('Aucune notification'), findsOneWidget);
  });

  testWidgets('Le thème et la sélection sont retrouvés au redémarrage', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'filiere': 'GI — Génie informatique',
      'semestre': 'S3',
      'groupe': 'G3',
      'themeSombre': false,
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('GI — Génie informatique'), findsOneWidget);
    expect(find.text('S3'), findsOneWidget);
  });

  testWidgets('Un profil mémorisé ouvre directement le planning', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selection':
          '{"filiere":"GI — Génie informatique","semestre":"S3","groupe":"G3"}',
      'profilMemorise': true,
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.text('CONTINUER'), findsNothing);
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Rechercher une séance'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
  });

  testWidgets('Un profil mémorisé invalide demande une nouvelle sélection', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selection':
          '{"filiere":"Filière supprimée","semestre":"S9","groupe":"G9"}',
      'profilMemorise': true,
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('CONTINUER'), findsOneWidget);
    expect(find.byTooltip('Rechercher une séance'), findsNothing);
  });

  testWidgets('L’accès administrateur demande le code temporaire', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await _ouvrirReglages(tester);
    await _ouvrirAccesAdmin(tester);
    await tester.enterText(find.byType(TextField), 'MAUVAIS');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('Code incorrect'), findsOneWidget);

    await _ouvrirAccesAdmin(tester);
    await tester.enterText(find.byType(TextField), 'TEST-ADMIN');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Administration'), findsOneWidget);
    expect(find.byTooltip('Modifier la séance'), findsWidgets);
  });

  testWidgets('Une séance supprimée par l’admin le reste après redémarrage', (
    WidgetTester tester,
  ) async {
    final stockage = StockageMemoire();
    Future<void> versAdmin() async {
      await tester.pumpWidget(_app(stockage: stockage));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONTINUER'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await _ouvrirReglages(tester);
      await _ouvrirAccesAdmin(tester);
      await tester.enterText(find.byType(TextField), 'TEST-ADMIN');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
    }

    await versAdmin();
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.byTooltip('Supprimer la séance').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await versAdmin();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('L’admin modifie une salle : alerte et historique', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await _ouvrirReglages(tester);
    await _ouvrirAccesAdmin(tester);
    await tester.enterText(find.byType(TextField), 'TEST-ADMIN');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Modifier la séance').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Salle 99');
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();

    expect(find.textContaining('→ Salle 99'), findsOneWidget);
    expect(find.text('Salles modifiées'), findsOneWidget);
    expect(find.text('5'), findsNothing);
  });

  testWidgets('Le centre de notifications affiche l’historique réel', (
    WidgetTester tester,
  ) async {
    final espion = NotificationsEspion();
    await tester.pumpWidget(_app(notifications: espion));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alertes').last);
    await tester.pumpAndSettle();

    expect(find.text('0 rappel(s) actif(s)'), findsOneWidget);
    expect(find.text('Aucune notification'), findsOneWidget);
    await tester.tap(find.text('Tester'));
    await tester.pumpAndSettle();
    expect(find.text('Test envoyé'), findsOneWidget);
    expect(espion.affichees, [
      'Test des notifications|Les notifications de l’emploi du temps fonctionnent.',
    ]);
  });

  testWidgets('Le rappel d’une séance se programme depuis son détail', (
    WidgetTester tester,
  ) async {
    final espion = NotificationsEspion();
    await tester.pumpWidget(_app(notifications: espion));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vue semaine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Programmation orientée objet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(espion.programmees.length, semainesProgrammees);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(espion.programmees, isEmpty);
  });

  group('Règles du planning', () {
    test('Les horaires qui se chevauchent sont détectés', () {
      expect(horairesSeChevauchent('08:00 - 10:00', '09:00 - 11:00'), isTrue);
      expect(horairesSeChevauchent('08:00 - 10:00', '10:00 - 12:00'), isFalse);
      expect(lireHoraire('10:00 - 08:00'), isNull);
      expect(seanceEnConflit([_seance()], '09:00 - 10:00')?.matiere, 'Algèbre');
    });

    test('Changer puis rétablir la salle efface l’alerte', () {
      final modifiee = _seance(salle: 'Salle 2', ancienne: 'Salle 1');
      expect(ancienneSalleApresModification(_seance(), 'Salle 2'), 'Salle 1');
      expect(ancienneSalleApresModification(modifiee, 'Salle 3'), 'Salle 1');
      expect(ancienneSalleApresModification(modifiee, 'Salle 1'), isNull);
      expect(salleModifiee(modifiee), isTrue);
      expect(salleModifiee(_seance()), isFalse);
    });
  });

  group('Règles des rappels', () {
    test('Le prochain rappel tombe 15 min avant le début', () {
      // Mercredi 2 décembre 2026, 10 h : le lundi suivant est le 7.
      final rappels = prochainsRappels(
        jour: 0,
        horaire: '08:00 - 10:00',
        maintenant: DateTime(2026, 12, 2, 10),
      );
      expect(rappels.first, DateTime(2026, 12, 7, 7, 45));
      expect(rappels.length, semainesProgrammees);
      expect(rappels[1], DateTime(2026, 12, 14, 7, 45));
    });

    test('Un rappel déjà passé aujourd’hui saute à la semaine suivante', () {
      final rappels = prochainsRappels(
        jour: 2,
        horaire: '08:00 - 10:00',
        maintenant: DateTime(2026, 12, 2, 8),
      );
      expect(rappels.first, DateTime(2026, 12, 9, 7, 45));
      final aujourdhui = prochainsRappels(
        jour: 2,
        horaire: '14:00 - 16:00',
        maintenant: DateTime(2026, 12, 2, 8),
      );
      expect(aujourdhui.first, DateTime(2026, 12, 2, 13, 45));
    });

    test('La clé du rappel ignore la salle et l’id est stable', () {
      expect(
        cleRappel(_g1, 0, _seance(salle: 'A')),
        cleRappel(_g1, 0, _seance(salle: 'B')),
      );
      expect(idNotification('x', 1), idNotification('x', 1));
      expect(idNotification('x', 1), isNot(idNotification('x', 2)));
    });

    test('Un jour hors planning ne génère pas de rappels', () {
      expect(
        prochainsRappels(
          jour: 6,
          horaire: '08:00 - 10:00',
          maintenant: DateTime(2026, 12, 2, 8),
        ),
        isEmpty,
      );
    });
  });

  group('Providers', () {
    test(
      'Les notifications demandent une permission avant activation',
      () async {
        SharedPreferences.setMockInitialValues({});
        const prefs = SharedPreferencesRepository();
        final rappels = RappelsProvider(
          preferences: prefs,
          notifications: NotificationsEspion(permission: false),
        );

        await rappels.charger();
        expect(rappels.actives, isFalse);
        await expectLater(
          rappels.definirActives(true),
          throwsA(isA<RappelImpossible>()),
        );
        expect(rappels.actives, isFalse);
        expect((await prefs.chargerReglages()).notificationsActives, isNull);

        final serviceAutorise = NotificationsEspion();
        final notificationsAutorisees = RappelsProvider(
          preferences: prefs,
          notifications: serviceAutorise,
        );
        await notificationsAutorisees.definirActives(true);
        expect(notificationsAutorisees.actives, isTrue);
        expect((await prefs.chargerReglages()).notificationsActives, isTrue);
      },
    );

    test('Une erreur de lecture peut être relancée', () async {
      SharedPreferences.setMockInitialValues({});
      final rappels = RappelsProvider(
        preferences: _PreferencesLectureEchecUneFois(),
        notifications: NotificationsEspion(),
      );

      await expectLater(rappels.charger(), throwsStateError);
      expect(rappels.erreur, isA<StateError>());

      await rappels.charger();
      expect(rappels.erreur, isNull);
    });

    test(
      'Le planning enregistre chaque modification et refuse un conflit',
      () async {
        final stockage = StockageMemoire();
        final depot = PlanningPersistantRepository(
          source: const _SourceVide(),
          stockage: stockage,
        );
        final planning = PlanningProvider(depot);
        await planning.charger(_g1);
        await planning.ajouter(0, _seance());
        expect(stockage.donnees[_g1.cle]![0], hasLength(1));

        await expectLater(
          planning.ajouter(0, _seance(horaire: '09:00 - 11:00', matiere: 'B')),
          throwsA(isA<ConflitHoraire>()),
        );
        expect(planning.totalSeances, 1);

        // Modifier la salle d'une séance sans changer son créneau reste permis,
        // même si le planning contient déjà des séances simultanées.
        await planning.ajouter(1, _seance(matiere: 'C'));
        await planning.ajouter(
          1,
          _seance(horaire: '14:00 - 16:00', matiere: 'D'),
        );
        final c = planning.seances[1]!.first;
        await planning.modifier(
          ancienJour: 1,
          ancienne: c,
          nouveauJour: 1,
          nouvelle: _seance(
            matiere: 'C',
            salle: 'Salle 9',
            ancienne: 'Salle 1',
          ),
        );
        expect(planning.seances[1]!.any((x) => x.salle == 'Salle 9'), isTrue);
        await planning.supprimer(1, planning.seances[1]!.first);
        await planning.supprimer(1, planning.seances[1]!.first);
        await planning.supprimer(0, planning.seances[0]!.single);
        expect(planning.totalSeances, 0);
        // Un planning vide enregistré n'est pas remplacé par la source.
        expect(await stockage.lire(_g1), isNotNull);
      },
    );

    test('Une erreur d’écriture laisse le planning inchangé', () async {
      final planning = PlanningProvider(
        PlanningPersistantRepository(
          source: const _SourceVide(),
          stockage: _StockageEnPanne(),
        ),
      );
      await planning.charger(_g1);
      await expectLater(planning.ajouter(0, _seance()), throwsStateError);
      expect(planning.totalSeances, 0);
    });

    test('Le rappel est refusé hors téléphone ou sans permission', () async {
      SharedPreferences.setMockInitialValues({});
      const prefs = SharedPreferencesRepository();
      for (final service in [
        NotificationsEspion(disponible: false),
        NotificationsEspion(permission: false),
      ]) {
        final rappels = RappelsProvider(
          preferences: prefs,
          notifications: service,
        );
        await expectLater(
          rappels.definirActives(true),
          throwsA(isA<RappelImpossible>()),
        );
        expect(rappels.actives, isFalse);
        await expectLater(
          rappels.basculer(
            selection: _g1,
            jour: 0,
            seance: _seance(),
            actif: true,
          ),
          throwsA(isA<RappelImpossible>()),
        );
        expect(rappels.estActif(_g1, 0, _seance()), isFalse);
      }
    });

    test('Un changement de salle crée une alerte et garde le rappel', () async {
      SharedPreferences.setMockInitialValues({});
      final espion = NotificationsEspion();
      final rappels = RappelsProvider(
        preferences: const SharedPreferencesRepository(),
        notifications: espion,
        horloge: () => DateTime(2026, 12, 2, 8),
      );
      await rappels.definirActives(true);
      final avant = _seance();
      await rappels.basculer(
        selection: _g1,
        jour: 0,
        seance: avant,
        actif: true,
      );
      final apres = _seance(salle: 'Salle 2', ancienne: 'Salle 1');
      await rappels.suivreModification(
        selection: _g1,
        ancienJour: 0,
        ancienne: avant,
        nouveauJour: 0,
        nouvelle: apres,
      );

      expect(rappels.estActif(_g1, 0, apres), isTrue);
      expect(rappels.alertes.first.titre, 'Changement de salle');
      expect(espion.affichees.single, contains('Salle 1 → Salle 2'));
    });

    test('Une programmation partielle échoue sans activer le rappel', () async {
      SharedPreferences.setMockInitialValues({});
      final espion = _NotificationsEchecProgrammation();
      final rappels = RappelsProvider(
        preferences: const SharedPreferencesRepository(),
        notifications: espion,
        horloge: () => DateTime(2026, 12, 2, 8),
      );
      await rappels.definirActives(true);

      await expectLater(
        rappels.basculer(
          selection: _g1,
          jour: 0,
          seance: _seance(),
          actif: true,
        ),
        throwsStateError,
      );

      expect(espion.programmees, isEmpty);
      expect(rappels.estActif(_g1, 0, _seance()), isFalse);
    });

    test(
      'Les alertes peuvent être marquées comme lues et persistent',
      () async {
        SharedPreferences.setMockInitialValues({});
        const prefs = SharedPreferencesRepository();
        final rappels = RappelsProvider(
          preferences: prefs,
          notifications: NotificationsEspion(),
        );
        await rappels.definirActives(true);
        await rappels.envoyerTest();
        expect(rappels.nombreAlertesNonLues, 1);

        await rappels.marquerToutesLues();
        expect(rappels.nombreAlertesNonLues, 0);

        final recharges = RappelsProvider(
          preferences: prefs,
          notifications: NotificationsEspion(),
        );
        await recharges.charger();
        expect(recharges.alertes.single.lue, isTrue);
      },
    );

    test('Un rappel non sauvegardé est annulé', () async {
      SharedPreferences.setMockInitialValues({});
      final espion = NotificationsEspion();
      final rappels = RappelsProvider(
        preferences: _PreferencesSauvegardeRappelsEnEchec(),
        notifications: espion,
        horloge: () => DateTime(2026, 12, 2, 8),
      );
      await rappels.definirActives(true);

      await expectLater(
        rappels.basculer(
          selection: _g1,
          jour: 0,
          seance: _seance(),
          actif: true,
        ),
        throwsStateError,
      );

      expect(espion.programmees, isEmpty);
      expect(rappels.nombreRappels, 0);
      expect(rappels.alertes, isEmpty);
    });

    test('La sélection et les alertes sont relues après sauvegarde', () async {
      SharedPreferences.setMockInitialValues({});
      const prefs = SharedPreferencesRepository();
      await prefs.sauvegarderSelection(_g1);
      await prefs.sauvegarderTheme(sombre: false);
      final reglages = await prefs.chargerReglages();
      expect(reglages.selection, _g1);
      expect(reglages.themeSombre, isFalse);
    });
  });
}

class _NotificationsEchecProgrammation extends NotificationsEspion {
  int _appels = 0;

  @override
  Future<void> programmer({
    required int id,
    required String titre,
    required String texte,
    required DateTime quand,
  }) async {
    _appels++;
    if (_appels == 2) throw StateError('échec de programmation');
    await super.programmer(id: id, titre: titre, texte: texte, quand: quand);
  }
}

class _PreferencesLectureEchecUneFois extends SharedPreferencesRepository {
  bool _echec = true;

  @override
  Future<Reglages> chargerReglages() async {
    if (_echec) {
      _echec = false;
      throw StateError('lecture indisponible');
    }
    return super.chargerReglages();
  }
}

class _PreferencesSauvegardeRappelsEnEchec extends SharedPreferencesRepository {
  @override
  Future<void> sauvegarderRappels(Set<String> rappels) =>
      throw StateError('sauvegarde indisponible');
}

class _SourceVide implements SourcePlanning {
  const _SourceVide();

  @override
  Future<PlanningParJour> charger(Selection selection) async => {};
}

class _StockageEnPanne extends StockageMemoire {
  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) =>
      throw StateError('disque plein');
}

void _ignorerSeance(Seance seance) {}
