import 'package:emploi_du_temps/data/planning_persistant_repository.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';

class _StockageMemoire implements StockagePlanning {
  final dates = <String, DateTime>{};
  final plannings = <String, PlanningParJour>{};

  @override
  Future<void> effacer(Selection selection) async {
    plannings.remove(selection.cle);
    dates.remove(selection.cle);
  }

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    plannings[selection.cle] = planning;
  }

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {
    dates[selection.cle] = date;
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async =>
      dates[selection.cle];

  @override
  Future<PlanningParJour?> lire(Selection selection) async =>
      plannings[selection.cle];
}

class _SourcePlanning implements SourcePlanning {
  _SourcePlanning({this.erreur, this.planning = const {}});

  final Object? erreur;
  final PlanningParJour planning;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final exception = erreur;
    if (exception != null) throw exception;
    return planning;
  }
}

void main() {
  const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');

  test('la première lecture copie la source dans le stockage local', () async {
    final stockage = _StockageMemoire();
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(planning: {0: []}),
      stockage: stockage,
    );

    expect(await depot.charger(selection), {0: []});
    expect(stockage.plannings[selection.cle], {0: []});
    expect(stockage.dates[selection.cle], isNotNull);
  });

  test('les lectures suivantes relisent uniquement l’appareil', () async {
    final stockage = _StockageMemoire();
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(planning: {0: []}),
      stockage: stockage,
    );
    await depot.charger(selection);

    final modifie = {
      0: [
        Seance(
          type: 'CM',
          matiere: 'IA',
          enseignant: 'Professeur',
          horaire: '08:00 - 10:00',
          salle: 'Amphi A',
        ),
      ],
    };
    await stockage.ecrire(selection, modifie);

    expect(await depot.charger(selection), modifie);
  });

  test('les modifications locales sont enregistrées et datées', () async {
    final stockage = _StockageMemoire();
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(),
      stockage: stockage,
    );
    final planning = {
      0: [
        Seance(
          type: 'TD',
          matiere: 'IA',
          enseignant: 'Professeur',
          horaire: '08:00 - 10:00',
          salle: 'Salle 2',
        ),
      ],
    };

    await depot.enregistrer(selection, planning);

    expect(stockage.plannings[selection.cle], planning);
    expect(await depot.derniereSynchronisation(selection), isNotNull);
  });

  test('réinitialiser efface la copie locale', () async {
    final stockage = _StockageMemoire();
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(planning: {0: []}),
      stockage: stockage,
    );
    await depot.charger(selection);

    await depot.reinitialiser(selection);

    expect(stockage.plannings[selection.cle], isNull);
  });
}
