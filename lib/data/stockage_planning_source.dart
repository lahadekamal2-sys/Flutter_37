import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'stockage_planning.dart';

/// Read-only view of schedules already saved on this device.
class StockagePlanningSource implements SourcePlanning {
  const StockagePlanningSource(this._stockage);

  final StockagePlanning _stockage;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final planning = await _stockage.lire(selection);
    if (planning == null) {
      throw StateError('Aucune copie locale de ce planning n’est disponible.');
    }
    return planning;
  }
}
