import 'package:emploi_du_temps/data/catalogue_local_repository.dart';
import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/stockage_planning_preferences.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CatalogueStockage implements CatalogueStockage {
  PlanningCatalogue catalogue = {};

  @override
  Future<PlanningCatalogue> lireCatalogue() async => catalogue;

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue value) async {
    catalogue = value;
  }
}

class _CatalogueSource implements CatalogueRepository {
  _CatalogueSource(this.charger);

  final Future<PlanningCatalogue> Function() charger;

  @override
  Future<PlanningCatalogue> chargerCatalogue() => charger();
}

void main() {
  const catalogue = {
    'Informatique': {
      'S1': ['G1', 'G2'],
    },
  };

  test(
    'le catalogue distant valide est conservé dans le stockage local',
    () async {
      final stockage = _CatalogueStockage();
      final repository = CatalogueLocalRepository(
        stockage: stockage,
        sourceDistante: _CatalogueSource(() async => catalogue),
      );

      expect(await repository.chargerCatalogue(), catalogue);
      expect(stockage.catalogue, catalogue);
    },
  );

  test('le dernier catalogue local est utilisé si le serveur échoue', () async {
    final stockage = _CatalogueStockage()..catalogue = catalogue;
    final repository = CatalogueLocalRepository(
      stockage: stockage,
      sourceDistante: _CatalogueSource(
        () async => throw const SourceIndisponibleException(),
      ),
    );

    expect(await repository.chargerCatalogue(), catalogue);
  });

  test('ne masque pas un catalogue invalide par le cache', () async {
    final stockage = _CatalogueStockage()..catalogue = catalogue;
    final repository = CatalogueLocalRepository(
      stockage: stockage,
      sourceDistante: _CatalogueSource(
        () async => throw const FormatException('réponse invalide'),
      ),
    );

    await expectLater(repository.chargerCatalogue(), throwsFormatException);
  });

  test(
    'sans source distante, le catalogue local est utilisé directement',
    () async {
      final stockage = _CatalogueStockage()..catalogue = catalogue;
      final repository = CatalogueLocalRepository(stockage: stockage);

      expect(await repository.chargerCatalogue(), catalogue);
    },
  );

  test('le stockage preferences relit un catalogue valide', () async {
    SharedPreferences.setMockInitialValues({});
    const stockage = StockagePlanningPreferences();

    await stockage.ecrireCatalogue(catalogue);

    expect(await stockage.lireCatalogue(), catalogue);
  });

  test('le stockage preferences rejette un catalogue local invalide', () async {
    SharedPreferences.setMockInitialValues({
      'catalogue_planning_cache': '{"Informatique":{"S1":[1]}}',
    });
    const stockage = StockagePlanningPreferences();

    await expectLater(stockage.lireCatalogue(), throwsFormatException);
  });
}
