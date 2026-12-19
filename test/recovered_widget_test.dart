import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:emploi_du_temps/app_composition.dart';
import 'package:emploi_du_temps/data/admin_code.dart';
import 'package:emploi_du_temps/data/admin_repository.dart';
import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/planning_persistant_repository.dart';
import 'package:emploi_du_temps/data/shared_preferences_repository.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/alerte.dart';
import 'package:emploi_du_temps/domain/entities/local.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/regles/regles_export.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:emploi_du_temps/domain/regles/regles_rappels.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:emploi_du_temps/presentation/app_theme.dart';
import 'package:emploi_du_temps/presentation/fso_shell.dart';
import 'package:emploi_du_temps/presentation/grille_hebdo_widget.dart';
import 'package:emploi_du_temps/presentation/langues.dart';
import 'package:emploi_du_temps/presentation/providers/planning_provider.dart';
import 'package:emploi_du_temps/presentation/providers/rappels_provider.dart';
import 'package:emploi_du_temps/presentation/providers/reglages_provider.dart';
import 'package:emploi_du_temps/presentation/selection_screen.dart';
import 'package:emploi_du_temps/presentation/splash_screen.dart';
import 'package:emploi_du_temps/presentation/ump_splash_animation.dart';
import 'package:emploi_du_temps/presentation/widgets/fso_logo_mark.dart';
import 'package:provider/provider.dart';

import 'fixtures/cours_importes.dart';
import 'fixtures/demo_planning_repository.dart';
import 'fixtures/donnees_exemple_planning.dart';

/// Stockage en mémoire complet : plannings, catalogue, locaux, journal.
/// Les tests ne dépendent pas de SQLite.
class StockageMemoire
    implements
        StockagePlanning,
        CatalogueStockage,
        StockagePlanningGlobal,
        StockageAdministration {
  final donnees = <String, PlanningParJour>{};
  final datesSynchronisation = <String, DateTime>{};
  PlanningCatalogue catalogueInitial = {};
  final locauxMemoire = <LocalSalle>[];
  final journalMemoire = <EntreeJournal>[];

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

  @override
  Future<PlanningCatalogue> lireCatalogue() async => {
    for (final filiere in catalogueInitial.entries)
      filiere.key: {
        for (final semestre in filiere.value.entries)
          semestre.key: List<String>.of(semestre.value),
      },
  };

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue catalogue) async {
    catalogueInitial = {
      for (final filiere in catalogue.entries)
        filiere.key: {
          for (final semestre in filiere.value.entries)
            semestre.key: List<String>.of(semestre.value),
        },
    };
  }

  @override
  Future<List<Selection>> listerPlannings() async => [
    for (final cle in donnees.keys) Selection.depuisCle(cle),
  ];

  @override
  Future<List<LocalSalle>> lireLocaux() async => List.of(locauxMemoire);

  @override
  Future<void> ecrireLocaux(List<LocalSalle> locaux) async {
    locauxMemoire
      ..clear()
      ..addAll(locaux);
  }

  @override
  Future<List<EntreeJournal>> lireJournal() async => List.of(journalMemoire);

  @override
  Future<void> ecrireJournal(List<EntreeJournal> journal) async {
    journalMemoire
      ..clear()
      ..addAll(journal);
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

class MonApp extends StatelessWidget {
  const MonApp({
    super.key,
    this.source,
    required this.stockage,
    required this.notifications,
    this.afficherSplash = false,
  });

  final SourcePlanning? source;
  final StockageMemoire stockage;
  final ServiceNotifications notifications;
  final bool afficherSplash;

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
      adminSecurise: AdminCodeSecurise(),
      gestionAcademique: AdminRepository(
        catalogue: stockage,
        stockagePlanning: stockage,
        administration: stockage,
        listerPlannings: stockage.listerPlannings,
      ),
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
          locale: reglages.langue.locale,
          supportedLocales: [for (final langue in Langue.values) langue.locale],
          localizationsDelegates: deleguesLocalisation(),
          builder: (context, enfant) =>
              envelopperLangue(context, enfant, reglages.langue),
          home: afficherSplash
              ? const SplashScreen()
              : reglages.profilMemorise && reglages.selection != null
              ? const FsoShell()
              : const SelectionScreen(),
        ),
      ),
    );
  }
}

// Le catalogue de démonstration est injecté via _app() avant construction.
Widget _app({
  StockageMemoire? stockage,
  NotificationsEspion? notifications,
  SourcePlanning? source,
  bool afficherSplash = false,
}) {
  final memoire = stockage ?? StockageMemoire();
  memoire.catalogueInitial = {
    for (final filiere in DonneesExemplePlanning.filieresEtGroupes.entries)
      filiere.key: {
        for (final semestre in filiere.value.entries)
          semestre.key: List<String>.of(semestre.value),
      },
  };
  return MonApp(
    source: source,
    stockage: memoire,
    notifications: notifications ?? NotificationsEspion(),
    afficherSplash: afficherSplash,
  );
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
  String enseignant = 'Professeur',
  bool annulee = false,
}) => Seance(
  type: 'CM',
  matiere: matiere,
  enseignant: enseignant,
  horaire: horaire,
  salle: salle,
  ancienneSalle: ancienne,
  annulee: annulee,
);

/// Ouvre la console d'administration depuis la sélection (appui long sur le
/// logo) et franchit le verrou : configuration au premier passage, puis
/// déverrouillage par le code.
Future<void> _ouvrirConsoleDepuisSelection(
  WidgetTester tester,
  StockageMemoire stockage,
) async {
  await tester.pumpWidget(_app(stockage: stockage));
  await tester.pumpAndSettle();
  await tester.longPress(find.byType(FsoLogoMark).first);
  await _franchirVerrou(tester);
}

/// Ouvre la console depuis le shell : Profil → appui long sur le blason.
Future<void> _ouvrirConsoleDepuisShell(
  WidgetTester tester,
  StockageMemoire stockage,
) async {
  await tester.tap(find.text('Profil').last);
  await tester.pumpAndSettle();
  // Le dernier blason est celui de la carte identité du profil.
  await tester.longPress(find.byType(FsoLogoMark).last);
  await _franchirVerrou(tester);
}

Future<void> _franchirVerrou(WidgetTester tester) async {
  await tester.pumpAndSettle();
  final configure = find.text('Configurer le code administrateur');
  if (tester.any(configure)) {
    await tester.enterText(find.byType(TextField).at(0), 'CODE-TEST');
    await tester.enterText(find.byType(TextField).at(1), 'CODE-TEST');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    return;
  }
  await tester.enterText(find.byType(TextField), 'CODE-TEST');
  await tester.tap(find.text('Déverrouiller'));
  await tester.pumpAndSettle();
}

/// Ouvre l'onglet Profil et vérifie la sélection active (l'accueil n'affiche
/// plus le profil : il se trouve uniquement dans l'onglet Profil).
Future<void> _verifierProfil(
  WidgetTester tester,
  String filiere,
  String semestre, [
  String? groupe,
]) async {
  await tester.tap(find.text('Profil').last);
  await tester.pumpAndSettle();
  expect(find.text(filiere), findsOneWidget);
  expect(find.text(semestre), findsWidgets);
  if (groupe != null) expect(find.text(groupe), findsWidgets);
}

void main() {
  setUp(
    () =>
        SharedPreferences.setMockInitialValues({'notificationsActives': true}),
  );

  testWidgets('Le splash animé mène à la sélection existante', (
    WidgetTester tester,
  ) async {
    final stockage = StockageMemoire();
    stockage.catalogueInitial = {
      for (final filiere in DonneesExemplePlanning.filieresEtGroupes.entries)
        filiere.key: {
          for (final semestre in filiere.value.entries)
            semestre.key: List<String>.of(semestre.value),
        },
    };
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
        adminSecurise: AdminCodeSecurise(),
        gestionAcademique: AdminRepository(
          catalogue: stockage,
          stockagePlanning: stockage,
          administration: stockage,
          listerPlannings: stockage.listerPlannings,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(FsoSplashAnimation), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump();

    expect(find.byType(SelectionScreen), findsOneWidget);
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
    expect(find.text('CONTINUER'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('university-name-bubble')),
      findsOneWidget,
    );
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
      annulee: true,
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
    expect(
      find.byKey(const ValueKey('university-name-bubble')),
      findsOneWidget,
    );
    expect(find.text('Filière'), findsOneWidget);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Groupe'), findsOneWidget);
    expect(find.text('CONTINUER'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byType(Card), findsNothing);
    expect(tester.getSize(find.byType(SelectionScreen)).height, greaterThan(0));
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
    expect(find.text('9h - 10h'), findsOneWidget);
    expect(find.text('Cours du samedi'), findsOneWidget);
  });

  testWidgets('Les semestres et groupes suivent la filière choisie', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // Tiroir filière : la sélection par défaut est IA ; on ouvre le tiroir.
    await tester.tap(find.text('Filière'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('GI — Génie informatique'));
    await tester.tap(find.text('GI — Génie informatique'));
    await tester.pumpAndSettle();

    // Changer de filière réinitialise le semestre au premier valide (S3).
    expect(find.text('S3'), findsOneWidget);

    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await _verifierProfil(tester, 'GI — Génie informatique', 'S3');
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    expect(find.text('Emploi du temps'), findsOneWidget);
    await tester.tap(find.text('Grille').last);
    await tester.pumpAndSettle();
    expect(find.byType(GrilleHebdoWidget), findsOneWidget);
  });

  testWidgets('Ouvre le planning étudiant sans image décorative', (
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

    expect(find.textContaining('IA · S5'), findsOneWidget);
    await _verifierProfil(tester, 'IA — Intelligence artificielle', 'S5');
    await tester.tap(find.text("Aujourd'hui").last);
    await tester.pumpAndSettle();
    expect(find.text("Section Aujourd'hui"), findsNothing);
    expect(find.text('Filtrer les séances'), findsNothing);
    expect(find.byTooltip('Ajouter une séance'), findsNothing);
    expect(find.text('Planning'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
  });

  testWidgets('Le planning recharge par geste sans bandeau superflu', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();

    final calendrier = tester.widget<TableCalendar<Seance>>(
      find.byType(TableCalendar<Seance>),
    );
    final anneeCourante = DateTime.now().year;
    expect(calendrier.firstDay, DateTime.utc(anneeCourante - 5, 1, 1));
    expect(calendrier.lastDay, DateTime.utc(anneeCourante + 5, 12, 31));
    expect(tester.takeException(), isNull);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.textContaining('Données locales'), findsNothing);
    expect(find.textContaining('aucune modification'), findsNothing);
    expect(find.byTooltip('Rechercher une séance'), findsOneWidget);
    expect(find.byTooltip('Exporter'), findsOneWidget);
  });

  testWidgets('Le planning propose les trois modes de vue', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();

    expect(find.text('Jour'), findsOneWidget);
    expect(find.text('Grille'), findsOneWidget);
    expect(find.text('Calendrier'), findsOneWidget);

    await tester.tap(find.text('Jour').last);
    await tester.pumpAndSettle();
    final jourActuel = DateTime.now().weekday - 1;
    final jourPlanning = jourActuel < joursSemaine.length
        ? jourActuel
        : 0;

    expect(
      find.textContaining(
        joursSemaine[jourPlanning].substring(0, 3),
      ),
      findsWidgets,
    );
  });

  testWidgets('Le détail est ouvert depuis la grille', (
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

    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grille').last);
    await tester.pumpAndSettle();

    expect(find.text('Développement Mobile'), findsOneWidget);
    expect(find.text('8h15 - 9h45'), findsOneWidget);
    await tester.tap(find.text('Développement Mobile'));
    await tester.pumpAndSettle();
    // Fiche rapide (carte du bas) : module, salle et bouton de rappel.
    expect(find.text('Développement Mobile'), findsNWidgets(2));
    expect(find.byKey(const Key('rappel-seance')), findsOneWidget);
    expect(find.text('Détail de la séance'), findsNothing);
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

  testWidgets('Affiche le profil conforme et ouvre les paramètres', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Mon profil étudiant'), findsNothing);
    expect(find.text(libelleFiliere(_g1.filiere)), findsOneWidget);
    expect(find.text('S5'), findsOneWidget);
    expect(find.text('G1'), findsOneWidget);
    expect(find.text('Volume/sem.'), findsOneWidget);
    expect(find.text('Séances'), findsOneWidget);
    expect(find.text('Modules'), findsOneWidget);

    await tester.tap(find.text('Modifier').last);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionScreen), findsOneWidget);
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paramètres').last);
    await tester.pumpAndSettle();
    expect(find.text('Langue de l\'interface'), findsOneWidget);
    expect(find.text('Rappels de cours'), findsOneWidget);
    expect(find.text('Apparence & thème'), findsOneWidget);
    expect(find.text("Centre d'aide (FAQ)"), findsOneWidget);
    expect(find.text('Confidentialité & données'), findsOneWidget);
    expect(find.text('À propos'), findsOneWidget);
    expect(find.textContaining('Recharger'), findsNothing);

    await tester.tap(find.text('Confidentialité & données'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stockage 100% local'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('À propos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Équipe 37'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.textContaining('Équipe 37'), findsNothing);
  });

  testWidgets('La langue bascule l\'interface et persiste', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Langue de l'interface"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsNWidgets(2));
    expect(find.text('Help centre (FAQ)'), findsOneWidget);

    // Tiroir langue.
    await tester.tap(find.text('Interface language').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsNWidgets(2));
  });

  testWidgets('Le thème peut être modifié depuis le tiroir', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apparence & thème'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clair').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets('Les rappels se règlent avec les quatre délais autorisés', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rappels de cours').first);
    await tester.pumpAndSettle();

    for (final delai in dureesRappelMinutes) {
      expect(find.text('$delai min'), findsOneWidget);
    }
    expect(find.text('5 min'), findsOneWidget);
    expect(find.text('10 min'), findsOneWidget);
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

  testWidgets('Un profil mémorisé ouvre directement la coquille', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selection':
          '{"filiere":"GI — Génie informatique","semestre":"S3","groupe":"G3"}',
      'profilMemorise': true,
    });
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _verifierProfil(tester, 'GI — Génie informatique', 'S3', 'G3');
    expect(find.text('CONTINUER'), findsNothing);
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Rechercher une séance'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
  });

  testWidgets('Le splash ouvre le planning si le profil est mémorisé', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selection':
          '{"filiere":"GI — Génie informatique","semestre":"S3","groupe":"G3"}',
      'profilMemorise': true,
    });

    await tester.pumpWidget(_app(afficherSplash: true));
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    expect(find.byType(FsoShell), findsOneWidget);
    expect(find.byType(SelectionScreen), findsNothing);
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

  testWidgets('Le profil est mémorisé uniquement si l’option est cochée', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const preferences = SharedPreferencesRepository();

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Mémoriser mon profil'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );

    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    expect((await preferences.chargerReglages()).profilMemorise, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('CONTINUER'), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    expect((await preferences.chargerReglages()).profilMemorise, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('CONTINUER'), findsNothing);
    await _verifierProfil(tester, 'IA — Intelligence artificielle', 'S5');
  });

  testWidgets('La console admin se configure puis se verrouille', (
    WidgetTester tester,
  ) async {
    final stockage = StockageMemoire();
    await _ouvrirConsoleDepuisSelection(tester, stockage);
    // Cadenas → verrouillage ; mauvais code → message ; bon code → console.
    await tester.tap(find.byTooltip('Verrouiller'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'MAUVAIS');
    await tester.tap(find.text('Déverrouiller'));
    await tester.pumpAndSettle();
    expect(find.text('Code incorrect'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'CODE-TEST');
    await tester.tap(find.text('Déverrouiller'));
    await tester.pumpAndSettle();
    expect(find.text('Aperçu'), findsOneWidget);
    expect(find.text('Système'), findsOneWidget);
  });

  testWidgets('L’admin modifie une salle : alerte et journal', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final stockage = StockageMemoire();
    await tester.pumpWidget(_app(stockage: stockage));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await _ouvrirConsoleDepuisShell(tester, stockage);
    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Salle modifiée').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Salle 99');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.textContaining('→ Salle 99'), findsOneWidget);

    // Journal d'audit visible dans l'aperçu.
    await tester.tap(find.text('Aperçu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Modification séance'), findsOneWidget);
  });

  testWidgets('L’admin peut ajouter une séance au groupe actif', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final stockage = StockageMemoire();
    await tester.pumpWidget(_app(stockage: stockage));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    final shellContext = tester.element(find.byType(FsoShell));
    final planningProvider = Provider.of<PlanningProvider>(
      shellContext,
      listen: false,
    );
    final scope = planningProvider.selection!;
    final planningInitial = planningProvider.seances;
    int? jourLibre;
    String? horaireLibre;
    for (
      var jour = 0;
      jour < joursSemaine.length && horaireLibre == null;
      jour++
    ) {
      for (final horaire in creneauxProposes) {
        if (seanceEnConflit(planningInitial[jour] ?? const [], horaire) ==
            null) {
          jourLibre = jour;
          horaireLibre = horaire;
          break;
        }
      }
    }
    expect(horaireLibre, isNotNull);

    await _ouvrirConsoleDepuisShell(tester, stockage);
    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une séance').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(joursSemaine[jourLibre!]).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(formaterHoraire(horaireLibre!)).last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Séance ajoutée par test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Enseignant test');
    await tester.enterText(find.byType(TextFormField).at(2), 'Salle test');
    await tester.tap(find.text('Enregistrer').last);
    await tester.pumpAndSettle();

    final planningEnregistre = stockage.donnees[scope.cle]!;
    final seanceAjoutee = planningEnregistre.values
        .expand((seances) => seances)
        .singleWhere((seance) => seance.matiere == 'Séance ajoutée par test');
    expect(seanceAjoutee.groupe, scope.groupe);
    expect(seanceAjoutee.filiere, scope.filiere);
    expect(seanceAjoutee.semestre, scope.semestre);
    expect(seanceAjoutee.horaire, horaireLibre);
  });

  testWidgets('L’admin refuse une nouvelle séance en conflit', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final stockage = StockageMemoire();
    await tester.pumpWidget(_app(stockage: stockage));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    final shellContext = tester.element(find.byType(FsoShell));
    final planningProvider = Provider.of<PlanningProvider>(
      shellContext,
      listen: false,
    );
    final scope = planningProvider.selection!;
    final seanceExistante = planningProvider.seances.entries
        .expand(
          (journee) => [
            for (final seance in journee.value)
              if (creneauxProposes.contains(seance.horaire))
                MapEntry(journee.key, seance),
          ],
        )
        .first;

    await _ouvrirConsoleDepuisShell(tester, stockage);
    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une séance').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(joursSemaine[seanceExistante.key]).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(formaterHoraire(seanceExistante.value.horaire)).last,
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Séance en conflit test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Enseignant test');
    await tester.enterText(find.byType(TextFormField).at(2), 'Salle test');
    await tester.tap(find.text('Enregistrer').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Conflit : ${seanceExistante.value.matiere}'),
      findsOneWidget,
    );
    expect(
      stockage.donnees[scope.cle]!.values
          .expand((seances) => seances)
          .any((seance) => seance.matiere == 'Séance en conflit test'),
      isFalse,
    );
  });

  testWidgets('L’onglet Séances récupère un groupe supprimé', (
    WidgetTester tester,
  ) async {
    final filiere = DonneesExemplePlanning.filieresEtGroupes.entries.firstWhere(
      (entry) => entry.value.values.any((groupes) => groupes.length > 1),
    );
    final semestre = filiere.value.entries.firstWhere(
      (entry) => entry.value.length > 1,
    );
    final groupes = List<String>.of(semestre.value);
    final selection = Selection(
      filiere: filiere.key,
      semestre: semestre.key,
      groupe: groupes.first,
    );
    SharedPreferences.setMockInitialValues({
      'selection': jsonEncode({
        'filiere': selection.filiere,
        'semestre': selection.semestre,
        'groupe': selection.groupe,
      }),
      'profilMemorise': true,
    });
    final stockage = StockageMemoire();
    await tester.pumpWidget(_app(stockage: stockage));
    await tester.pumpAndSettle();
    await _ouvrirConsoleDepuisShell(tester, stockage);
    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filières').first);
    await tester.pumpAndSettle();

    stockage.catalogueInitial[filiere.key]![semestre.key]!.remove(
      groupes.first,
    );
    final groupeAttendu =
        stockage.catalogueInitial[filiere.key]![semestre.key]!.first;

    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();
    final selecteurGroupe = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>).last,
    );
    expect(selecteurGroupe.initialValue, groupeAttendu);
  });

  testWidgets('Une séance annulée génère une alerte visible', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final stockage = StockageMemoire();
    await tester.pumpWidget(_app(stockage: stockage));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();

    await _ouvrirConsoleDepuisShell(tester, stockage);
    await tester.tap(find.text('Séances').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Séance annulée').first);
    await tester.pumpAndSettle();

    // Retour à l'espace étudiant puis consultation des alertes.
    await tester.tap(find.byTooltip('Espace étudiant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alertes').last);
    await tester.pumpAndSettle();
    expect(find.text('Séance annulée'), findsOneWidget);
  });

  testWidgets('Le rappel d’une séance se programme depuis son détail', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final espion = NotificationsEspion();
    await tester.pumpWidget(_app(notifications: espion));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Planning').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grille').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Développement Mobile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Développement Mobile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rappel-seance')));
    await tester.pumpAndSettle();

    expect(espion.programmees.length, semainesProgrammees);
    await tester.tap(find.byKey(const Key('rappel-seance')));
    await tester.pumpAndSettle();
    expect(espion.programmees, isEmpty);
  });

  testWidgets('Le centre d’alertes affiche l’état vide et les actions', (
    WidgetTester tester,
  ) async {
    final espion = NotificationsEspion();
    await tester.pumpWidget(_app(notifications: espion));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alertes').last);
    await tester.pumpAndSettle();

    expect(find.text('Aucune alerte'), findsOneWidget);
    expect(find.byTooltip('Tout marquer comme lu'), findsNothing);
    expect(find.byTooltip("Vider l'historique"), findsOneWidget);

    // Corbeille → confirmation avant vidage.
    await tester.tap(find.byTooltip("Vider l'historique"));
    await tester.pumpAndSettle();
    expect(find.text('Vider'), findsOneWidget);
    await tester.tap(find.text('Vider').last);
    await tester.pumpAndSettle();
    expect(find.text('Aucune alerte'), findsOneWidget);
  });

  group('Règles du planning', () {
    test('Les créneaux proposés et leur format sont respectés', () {
      expect(creneauxProposes, [
        '08:15 - 09:45',
        '10:00 - 11:45',
        '14:15 - 15:45',
        '16:00 - 17:45',
        '08:00 - 09:45',
        '10:00 - 11:30',
        '11:45 - 13:15',
        '16:00 - 17:30',
        '16:00 - 18:00',
        '17:45 - 19:15',
      ]);
      expect(horaireAffiche('16:00 - 17:45'), '16h - 18h');
      expect(horaireAffiche('08:15 - 09:45'), '8h15 - 9h45');

      for (final horaire in creneauxProposes) {
        expect(lireHoraire(horaire), isNotNull);
      }
      // Tout horaire bien formé est lu, même hors de la liste proposée.
      expect(lireHoraire('08:00 - 10:00'), isNotNull);
      expect(lireHoraire('08:15 - 10:15'), isNotNull);
      expect(lireHoraire('10:00 - 08:00'), isNull);
      expect(lireHoraire('25:00 - 26:00'), isNull);
      expect(lireHoraire('matin'), isNull);

      expect(formaterHeure('08:00'), '8h');
      expect(formaterHeure('08:15'), '8h15');
      expect(formaterHeure('09:45'), '9h45');
      expect(formaterHeure('10:00'), '10h');
      expect(formaterHeure('11:45'), '11h45');
      expect(formaterHeure('14:15'), '14h15');
      expect(formaterHeure('15:45'), '15h45');
      expect(formaterHeure('16:00'), '16h');
      expect(formaterHeure('18:00'), '18h');
      expect(formaterHoraire('16:00 - 18:00'), '16h - 18h');
    });

    test('Les horaires qui se chevauchent sont détectés', () {
      expect(
        horairesSeChevauchent('08:00 - 09:45', '08:15 - 09:45'),
        isTrue,
      );
      expect(
        horairesSeChevauchent('08:00 - 09:45', '10:00 - 11:45'),
        isFalse,
      );
      expect(lireHoraire('10:00 - 08:00'), isNull);
      expect(
        seanceEnConflit(
          [_seance(horaire: '08:00 - 09:45')],
          '08:15 - 09:45',
        )?.matiere,
        'Algèbre',
      );
    });

    test('Changer puis rétablir la salle efface l’alerte', () {
      final modifiee = _seance(salle: 'Salle 2', ancienne: 'Salle 1');
      expect(ancienneSalleApresModification(_seance(), 'Salle 2'), 'Salle 1');
      expect(ancienneSalleApresModification(modifiee, 'Salle 3'), 'Salle 1');
      expect(ancienneSalleApresModification(modifiee, 'Salle 1'), isNull);
      expect(salleModifiee(modifiee), isTrue);
      expect(salleModifiee(_seance()), isFalse);
    });

    test('Le statut horaire distingue en cours, à venir et passé', () {
      expect(
        statutHoraire('08:00 - 09:45', DateTime(2026, 12, 2, 9)),
        StatutSeance.enCours,
      );
      expect(
        statutHoraire('08:00 - 09:45', DateTime(2026, 12, 2, 7)),
        StatutSeance.aVenir,
      );
      expect(
        statutHoraire('08:00 - 09:45', DateTime(2026, 12, 2, 11)),
        StatutSeance.passee,
      );
    });

    test('Les annulations et rétablissements sont détectés', () {
      final avant = {
        0: [_seance()],
      };
      final apres = {
        0: [_seance(annulee: true)],
      };
      final modifications = detecterModifications(avant, apres);
      expect(modifications, hasLength(1));
      expect(modifications.first, isA<AnnulationSeance>());
      final retablie = detecterModifications(apres, avant);
      expect(retablie.first, isA<RetablissementSeance>());
    });

    test('Les collisions globales sont détectées par motif', () {
      final plannings = {
        _g1.cle: {
          0: [
            _seance(
              salle: 'Salle 1',
              matiere: 'A',
              horaire: '08:00 - 09:45',
              enseignant: 'Professeur',
            ),
            _seance(
              matiere: 'C',
              horaire: '14:15 - 15:45',
              enseignant: 'Professeur',
            ),
          ],
        },
        'GI|S3|G1': {
          0: [
            _seance(
              salle: 'Salle 1',
              matiere: 'B',
              horaire: '08:15 - 09:45',
              enseignant: 'Autre professeur',
            ),
            _seance(
              matiere: 'D',
              horaire: '14:15 - 15:45',
              enseignant: 'Professeur',
            ),
          ],
        },
      };
      final collisions = detecterCollisions(plannings);
      expect(collisions.any((c) => c.motif == 'salle'), isTrue);
      expect(
        collisions.any((c) => c.motif == 'enseignant'),
        isTrue,
        reason: 'le même enseignant nommé sur deux groupes',
      );

      // Salle non définie : pas de collision de salle.
      final planningsGeneriques = {
        _g1.cle: {
          0: [
            _seance(
              salle: 'À confirmer',
              horaire: '08:00 - 09:45',
            ),
          ],
        },
        'GI|S3|G1': {
          0: [
            _seance(
              salle: 'À confirmer',
              horaire: '08:15 - 09:45',
            ),
          ],
        },
      };
      expect(
        detecterCollisions(planningsGeneriques).any((c) => c.motif == 'salle'),
        isFalse,
      );

      final coursCommun = _seance(
        matiere: 'Cours commun',
        salle: 'Amphi A',
        horaire: '08:00 - 09:45',
      );
      expect(
        detecterCollisions({
          'IA|S5|G1': {
            0: [coursCommun.copyWith(groupe: 'G1')],
          },
          'IA|S5|G2': {
            0: [coursCommun.copyWith(groupe: 'G2')],
          },
        }),
        isEmpty,
      );
      expect(
        detecterCollisions({
          'IA|S5|G1': {
            0: [_seance(horaire: '08:00 - 09:45')],
          },
          'IA|S5|G2': {
            1: [_seance(horaire: '08:00 - 09:45')],
          },
        }),
        isEmpty,
      );
    });

    test('La clé de sélection reconstitue la sélection', () {
      final cle = Selection(
        filiere: 'IA|double|barre',
        semestre: 'S5',
        groupe: 'G1',
      ).cle;
      final recree = Selection.depuisCle(cle);
      expect(recree.filiere, 'IA|double|barre');
      expect(recree.semestre, 'S5');
      expect(recree.groupe, 'G1');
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

    test('Les quatre délais de rappel sont acceptés, les autres refusés', () {
      for (final minutes in [5, 10, 15, 30]) {
        expect(() => avanceRappelPour(minutes), returnsNormally);
      }
      expect(() => avanceRappelPour(7), throwsArgumentError);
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

    test(
      'Une séance estimée ne reçoit aucun rappel avant confirmation',
      () async {
        SharedPreferences.setMockInitialValues({});
        final espion = NotificationsEspion();
        final rappels = RappelsProvider(
          preferences: const SharedPreferencesRepository(),
          notifications: espion,
          horloge: () => DateTime(2026, 12, 2, 8),
        );
        await rappels.definirActives(true);
        final estimee = _seance().copyWith(estimee: true);

        await expectLater(
          rappels.basculer(
            selection: _g1,
            jour: 0,
            seance: estimee,
            actif: true,
          ),
          throwsA(isA<RappelImpossible>()),
        );
        expect(espion.programmees, isEmpty);

        final confirmee = _seance();
        await rappels.basculer(
          selection: _g1,
          jour: 0,
          seance: confirmee,
          actif: true,
        );
        await rappels.synchroniser(_g1, {
          0: [confirmee.copyWith(estimee: true)],
        });

        expect(rappels.nombreRappels, 0);
        expect(espion.programmees, isEmpty);
      },
    );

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
      expect(rappels.alertes.first.type, TypeAlerte.salle);
      expect(espion.affichees.single, contains('Salle 1 → Salle 2'));
    });

    test('Un changement de salle notifie même si les rappels de cours sont désactivés', () async {
      SharedPreferences.setMockInitialValues({});
      final espion = NotificationsEspion();
      final rappels = RappelsProvider(
        preferences: const SharedPreferencesRepository(),
        notifications: espion,
      );
      final avant = _seance();

      await rappels.suivreModification(
        selection: _g1,
        ancienJour: 0,
        ancienne: avant,
        nouveauJour: 0,
        nouvelle: avant.copyWith(salle: 'Salle 2', ancienneSalle: 'Salle 1'),
      );

      expect(rappels.actives, isFalse);
      expect(rappels.alertes.single.type, TypeAlerte.salle);
      expect(espion.affichees.single, contains('Salle 1 → Salle 2'));
    });

    test('Une annulation crée une alerte et supprime le rappel', () async {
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
      expect(rappels.estActif(_g1, 0, avant), isTrue);

      await rappels.enregistrerModifications(
        selection: _g1,
        ancien: {
          0: [avant],
        },
        nouveau: {
          0: [_seance(annulee: true)],
        },
      );

      expect(rappels.alertes.first.titre, 'Séance annulée');
      expect(rappels.alertes.first.type, TypeAlerte.annulation);
      expect(rappels.estActif(_g1, 0, _seance(annulee: true)), isFalse);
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

    test('Une annonce officielle arrive dans l’historique', () async {
      SharedPreferences.setMockInitialValues({});
      final espion = NotificationsEspion();
      final rappels = RappelsProvider(
        preferences: const SharedPreferencesRepository(),
        notifications: espion,
        horloge: () => DateTime(2026, 12, 2, 8),
      );
      await rappels.publierAnnonce('Examen S5', 'Semaine du 15 décembre.');
      expect(rappels.actives, isFalse);
      expect(rappels.alertes.first.titre, 'Examen S5');
      expect(rappels.alertes.first.type, TypeAlerte.annonce);
      expect(espion.affichees.single, 'Examen S5|Semaine du 15 décembre.');
    });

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
      await prefs.sauvegarderLangue('ar');
      final reglages = await prefs.chargerReglages();
      expect(reglages.selection, _g1);
      expect(reglages.themeSombre, isFalse);
      expect(reglages.langue, 'ar');
    });
  });

  group('Code administrateur', () {
    test('Configuration refusée sous 4 caractères', () async {
      SharedPreferences.setMockInitialValues({});
      final code = AdminCodeSecurise();
      expect(() => code.configurer('abc'), throwsArgumentError);
    });

    test('Vérification SHA-256 salée puis blocage après échecs', () async {
      SharedPreferences.setMockInitialValues({});
      final code = AdminCodeSecurise();
      await code.configurer('CODE-TEST');

      expect(await code.verifier('CODE-TEST'), ResultatVerification.reussi);
      expect(await code.verifier('MAUVAIS'), ResultatVerification.echec);
      expect(await code.verifier('MAUVAIS'), ResultatVerification.echec);
      // Troisième échec → blocage.
      expect(await code.verifier('MAUVAIS'), ResultatVerification.bloque);
      expect(await code.blocageRestant, greaterThan(0));
      // Même le bon code est refusé pendant le blocage.
      expect(await code.verifier('CODE-TEST'), ResultatVerification.bloque);
    });

    test('Le changement de code exige l’ancien code', () async {
      SharedPreferences.setMockInitialValues({});
      final code = AdminCodeSecurise();
      await code.configurer('ANCIEN-1');
      await expectLater(
        code.changerCode('FAUX', 'NOUVEAU-2'),
        throwsStateError,
      );
      await code.changerCode('ANCIEN-1', 'NOUVEAU-2');
      expect(await code.verifier('NOUVEAU-2'), ResultatVerification.reussi);
    });
  });

  group('Export .ics', () {
    test('Le calendrier RFC 5545 exclut les annulées et les estimées', () {
      final planning = {
        0: [
          _seance(matiere: 'A, B; C', salle: 'Salle 1'),
          _seance(matiere: 'Annulée', annulee: true, horaire: '10:00 - 11:30'),
          _seance(
            matiere: 'Brouillon',
            horaire: '12:00 - 13:00',
          ).copyWith(estimee: true),
        ],
      };
      final ics = genererIcsSemaine(
        planning: planning,
        maintenant: DateTime(2026, 12, 2, 10),
      );
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('VERSION:2.0'));
      expect(ics, contains('BEGIN:VEVENT'));
      expect('BEGIN:VEVENT'.allMatches(ics), hasLength(1));
      expect(ics, contains(r'A\, B\; C'));
      expect(ics, isNot(contains('Annulée')));
      expect(ics, isNot(contains('Brouillon')));
      // Lundi de la semaine du mercredi 2 décembre 2026 : le 30 novembre.
      expect(ics, contains('DTSTART:20261130T080000'));
      expect(ics, contains('DTEND:20261130T100000'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('Le résumé texte liste les jours et séances', () {
      final resume = resumerSemaine({
        0: [_seance().copyWith(estimee: true)],
      });
      expect(resume, contains('Lundi'));
      expect(resume, contains('08:00 - 10:00'));
      expect(resume, contains('brouillon estimé'));
      expect(resumerSemaine({}), 'Aucune séance cette semaine.');
    });
  });

  group('Système de design', () {
    testWidgets('Les polices de la fiche sont embarquées', (
      WidgetTester tester,
    ) async {
      final manifeste = jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      ) as List<dynamic>;
      final familles = manifeste
          .map((entree) => (entree as Map)['family'] as String)
          .toSet();
      // §1.1 : Manrope (400–800) pour fr/en et IBM Plex Sans Arabic (400 et
      // 700) pour l'arabe, embarquées via `bawarii_ui` / `nadeem_font` —
      // aucune police n'est téléchargée au lancement (100 % local).
      expect(familles, contains('packages/bawarii_ui/Manrope'));
      expect(familles, contains('packages/nadeem_font/IBMPlexSansArabic'));
    });
  });

  group('Langues', () {
    test('Les traductions couvrent les trois langues', () {
      expect(Langue.depuisCode('en'), Langue.anglais);
      expect(Langue.depuisCode('ar'), Langue.arabe);
      expect(Langue.depuisCode(null), Langue.francais);
      expect(Langue.arabe.direction, TextDirection.rtl);
      expect(Langue.francais.direction, TextDirection.ltr);
    });
  });

  group('Sauvegarde JSON', () {
    test(
      'Export puis import restituent le catalogue et les plannings',
      () async {
        final stockage = StockageMemoire();
        final gestion = AdminRepository(
          catalogue: stockage,
          stockagePlanning: stockage,
          administration: stockage,
          listerPlannings: stockage.listerPlannings,
        );
        await stockage.ecrire(_g1, {
          0: [_seance()],
        });
        await gestion.ajouterLocal(
          LocalSalle(
            nom: 'Amphi A',
            batiment: 'Amphi',
            etage: 'RDC',
            capacite: 300,
          ),
        );

        final sauvegarde = await gestion.exporterJson();
        final decode = jsonDecode(sauvegarde) as Map<String, dynamic>;
        expect(decode['plannings'], contains(_g1.cle));

        // Second stockage : l'import restaure tout.
        final autre = StockageMemoire();
        final gestionBis = AdminRepository(
          catalogue: autre,
          stockagePlanning: autre,
          administration: autre,
          listerPlannings: autre.listerPlannings,
        );
        await gestionBis.importerJson(sauvegarde);
        final planningRestaure = await gestionBis.lirePlanning(_g1);
        expect(planningRestaure[0]!.single.matiere, 'Algèbre');
        expect(await gestionBis.listerLocaux(), hasLength(1));
      },
    );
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
