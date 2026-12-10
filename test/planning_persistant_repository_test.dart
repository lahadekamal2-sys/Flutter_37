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
  _SourcePlanning({this.erreur});

  final Object? erreur;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final exception = erreur;
    if (exception != null) throw exception;
    return {0: []};
  }
}

void main() {
  const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');

  test(
    'Enregistre la date de synchronisation et la conserve hors ligne',
    () async {
      final stockage = _StockageMemoire();
      final source = _SourcePlanning();
      final depot = PlanningPersistantRepository(
        source: source,
        stockage: stockage,
        sourcePrioritaire: true,
      );

      await depot.charger(selection);
      final date = await depot.derniereSynchronisation(selection);
      expect(date, isNotNull);

      final depotHorsLigne = PlanningPersistantRepository(
        source: _SourcePlanning(erreur: const SourceIndisponibleException()),
        stockage: stockage,
        sourcePrioritaire: true,
      );
      await depotHorsLigne.charger(selection);

      expect(depotHorsLigne.derniereLectureHorsLigne, isTrue);
      expect(await depotHorsLigne.derniereSynchronisation(selection), date);
    },
  );

  test('ne masque pas une réponse API invalide avec le cache local', () async {
    final stockage = _StockageMemoire()
      ..plannings[selection.cle] = {0: <Seance>[]};
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(erreur: const FormatException('JSON invalide')),
      stockage: stockage,
      sourcePrioritaire: true,
    );

    await expectLater(depot.charger(selection), throwsFormatException);
    expect(depot.derniereLectureHorsLigne, isFalse);
  });

  test('Refuse une écriture distante sans source modifiable', () async {
    final stockage = _StockageMemoire();
    final depot = PlanningPersistantRepository(
      source: _SourcePlanning(),
      stockage: stockage,
      sourcePrioritaire: true,
    );

    await expectLater(depot.enregistrer(selection, const {}), throwsStateError);
    expect(stockage.plannings, isEmpty);
  });
}
