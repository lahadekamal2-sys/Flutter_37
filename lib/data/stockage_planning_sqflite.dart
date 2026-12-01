import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'stockage_planning.dart';

/// Stockage SQLite sur le téléphone (Android et iOS).
class StockagePlanningSqflite implements StockagePlanning {
  Future<Database>? _ouverture;

  Future<Database> get _base => _ouverture ??= _ouvrir();

  Future<Database> _ouvrir() async {
    return openDatabase(
      p.join(await getDatabasesPath(), 'emploi_du_temps.db'),
      version: 1,
      onCreate: (db, version) async {
        // Une ligne par planning enregistré, même s'il ne contient rien.
        await db.execute('CREATE TABLE plannings (cle TEXT PRIMARY KEY)');
        await db.execute('''
          CREATE TABLE seances (
            rang INTEGER PRIMARY KEY AUTOINCREMENT,
            cle TEXT NOT NULL,
            jour INTEGER NOT NULL,
            id INTEGER,
            filiere TEXT NOT NULL,
            semestre TEXT NOT NULL,
            groupe TEXT NOT NULL,
            type TEXT NOT NULL,
            matiere TEXT NOT NULL,
            enseignant TEXT NOT NULL,
            horaire TEXT NOT NULL,
            salle TEXT NOT NULL,
            ancienneSalle TEXT,
            date TEXT
          )
        ''');
      },
    );
  }

  @override
  Future<PlanningParJour?> lire(Selection selection) async {
    final db = await _base;
    final connu = await db.query(
      'plannings',
      where: 'cle = ?',
      whereArgs: [selection.cle],
    );
    if (connu.isEmpty) return null;

    final lignes = await db.query(
      'seances',
      where: 'cle = ?',
      whereArgs: [selection.cle],
      orderBy: 'jour, horaire',
    );
    final planning = <int, List<Seance>>{};
    for (final ligne in lignes) {
      planning
          .putIfAbsent(ligne['jour'] as int, () => [])
          .add(Seance.fromMap(ligne));
    }
    return planning;
  }

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    final db = await _base;
    // La transaction évite un planning à moitié écrit.
    await db.transaction((txn) async {
      await txn.insert('plannings', {
        'cle': selection.cle,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.delete('seances', where: 'cle = ?', whereArgs: [selection.cle]);
      for (final journee in planning.entries) {
        for (final seance in journee.value) {
          await txn.insert('seances', {
            ...seance.toMap(),
            'cle': selection.cle,
            'jour': journee.key,
          });
        }
      }
    });
  }

  @override
  Future<void> effacer(Selection selection) async {
    final db = await _base;
    await db.transaction((txn) async {
      for (final table in ['plannings', 'seances']) {
        await txn.delete(table, where: 'cle = ?', whereArgs: [selection.cle]);
      }
    });
  }
}
