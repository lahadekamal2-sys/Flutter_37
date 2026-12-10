import 'dart:async';

import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:emploi_du_temps/presentation/providers/planning_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _DepotPlanning implements PlanningRepository {
  final dateAncienne = Completer<DateTime?>();
  final ancienneDateDemandee = Completer<void>();
  final dateRecente = DateTime.utc(2026, 12, 4, 12);
  int chargements = 0;
  bool conflitProchaineEcriture = false;

  @override
  bool get derniereLectureHorsLigne => false;

  @override
  bool get actualisationAutomatiqueDisponible => false;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    chargements++;
    return {
      0: [
        Seance(
          type: 'CM',
          matiere: selection.groupe,
          enseignant: 'Professeur',
          horaire: '08:00 - 09:00',
          salle: 'Salle 1',
        ),
      ],
    };
  }

  @override
  Future<DateTime?> derniereSynchronisation(Selection selection) {
    if (selection.groupe == 'G1') {
      ancienneDateDemandee.complete();
      return dateAncienne.future;
    }
    return Future.value(dateRecente);
  }

  @override
  Future<void> enregistrer(
    Selection selection,
    PlanningParJour planning,
  ) async {
    if (conflitProchaineEcriture) {
      conflitProchaineEcriture = false;
      throw const PlanningVersionConflict(2);
    }
  }

  @override
  Future<void> reinitialiser(Selection selection) async {}
}

void main() {
  test(
    'Une ancienne lecture ne remplace pas la sélection la plus récente',
    () async {
      const ancienne = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');
      const recente = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G2');
      final depot = _DepotPlanning();
      final provider = PlanningProvider(depot);

      final chargementAncien = provider.charger(ancienne);
      await depot.ancienneDateDemandee.future;
      await provider.charger(recente);
      depot.dateAncienne.complete(DateTime.utc(2026, 12, 3));
      await chargementAncien;

      expect(provider.selection, recente);
      expect(provider.seances[0]?.single.matiere, 'G2');
      expect(provider.derniereSynchronisation, depot.dateRecente);
    },
  );

  test('Recharge le planning après un conflit de version', () async {
    const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G2');
    final depot = _DepotPlanning();
    final provider = PlanningProvider(depot);
    await provider.charger(selection);
    final seance = provider.seances[0]!.single;
    depot.conflitProchaineEcriture = true;

    await expectLater(
      provider.supprimer(0, seance),
      throwsA(isA<PlanningVersionConflict>()),
    );

    expect(depot.chargements, 2);
    expect(provider.seances[0]!.single.matiere, 'G2');
  });
}
