import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'admin_repository.dart' show StockageAdministration;
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

/// Stockage SQLite sur le téléphone (Android et iOS).
class StockagePlanningSqflite
    implements
        StockagePlanning,
        CatalogueStockage,
        StockagePlanningGlobal,
        StockageAdministration {
  Future<Database>? _ouverture;

  Future<Database> get _base => _ouverture ??= _ouvrir();

  Future<Database> _ouvrir() async {
    return openDatabase(
      p.join(await getDatabasesPath(), 'emploi_du_temps.db'),
      version: 6,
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
            annulee INTEGER NOT NULL DEFAULT 0,
            estimee INTEGER NOT NULL DEFAULT 0,
            date TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE locaux (
            rang INTEGER PRIMARY KEY AUTOINCREMENT,
            nom TEXT NOT NULL UNIQUE,
            batiment TEXT NOT NULL,
            etage TEXT NOT NULL,
            capacite INTEGER NOT NULL DEFAULT 0,
            bloc INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE journal (
            rang INTEGER PRIMARY KEY AUTOINCREMENT,
            action TEXT NOT NULL,
            cible TEXT NOT NULL,
            date TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE synchronisations (
            cle TEXT PRIMARY KEY,
            date TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE catalogue (
            filiere TEXT NOT NULL,
            semestre TEXT NOT NULL,
            groupe TEXT NOT NULL,
            PRIMARY KEY (filiere, semestre, groupe)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE synchronisations (
              cle TEXT PRIMARY KEY,
              date TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE catalogue (
              filiere TEXT NOT NULL,
              semestre TEXT NOT NULL,
              groupe TEXT NOT NULL,
              PRIMARY KEY (filiere, semestre, groupe)
            )
          ''');
          await db.execute('''
            INSERT OR IGNORE INTO catalogue (filiere, semestre, groupe)
            SELECT filiere, semestre, groupe FROM seances
          ''');
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE seances ADD COLUMN annulee INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE locaux (
              rang INTEGER PRIMARY KEY AUTOINCREMENT,
              nom TEXT NOT NULL UNIQUE,
              batiment TEXT NOT NULL,
              etage TEXT NOT NULL,
              capacite INTEGER NOT NULL DEFAULT 0,
              bloc INTEGER NOT NULL DEFAULT 1
            )
          ''');
          await db.execute('''
            CREATE TABLE journal (
              rang INTEGER PRIMARY KEY AUTOINCREMENT,
              action TEXT NOT NULL,
              cible TEXT NOT NULL,
              date TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 6) {
          await db.execute(
            'ALTER TABLE seances ADD COLUMN estimee INTEGER NOT NULL DEFAULT 0',
          );
        }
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
      await txn.insert('catalogue', {
        'filiere': selection.filiere,
        'semestre': selection.semestre,
        'groupe': selection.groupe,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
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
      await txn.delete(
        'plannings',
        where: 'cle = ?',
        whereArgs: [selection.cle],
      );
      await txn.delete('seances', where: 'cle = ?', whereArgs: [selection.cle]);
      await txn.delete(
        'synchronisations',
        where: 'cle = ?',
        whereArgs: [selection.cle],
      );
    });
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async {
    final db = await _base;
    final lignes = await db.query(
      'synchronisations',
      columns: ['date'],
      where: 'cle = ?',
      whereArgs: [selection.cle],
      limit: 1,
    );
    if (lignes.isEmpty) return null;
    return DateTime.tryParse(lignes.single['date'] as String)?.toUtc();
  }

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {
    final db = await _base;
    await db.insert('synchronisations', {
      'cle': selection.cle,
      'date': date.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<PlanningCatalogue> lireCatalogue() async {
    final lignes = await (await _base).query(
      'catalogue',
      orderBy: 'filiere, semestre, groupe',
    );
    final catalogue = <String, Map<String, List<String>>>{};
    for (final ligne in lignes) {
      final filiere = ligne['filiere']! as String;
      final semestre = ligne['semestre']! as String;
      final groupe = ligne['groupe']! as String;
      catalogue
          .putIfAbsent(filiere, () => {})
          .putIfAbsent(semestre, () => [])
          .add(groupe);
    }
    return catalogue;
  }

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue catalogue) async {
    final db = await _base;
    await db.transaction((transaction) async {
      await transaction.delete('catalogue');
      for (final filiere in catalogue.entries) {
        for (final semestre in filiere.value.entries) {
          for (final groupe in semestre.value) {
            await transaction.insert('catalogue', {
              'filiere': filiere.key,
              'semestre': semestre.key,
              'groupe': groupe,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      }
    });
  }

  @override
  Future<List<Selection>> listerPlannings() async {
    final lignes = await (await _base).query('plannings');
    final selections = <Selection>[];
    for (final ligne in lignes) {
      try {
        selections.add(Selection.depuisCle(ligne['cle'] as String));
      } on FormatException {
        // Clé illisible : ignorée sans casser la console.
      }
    }
    return selections;
  }

  // ─── Locaux & journal d'audit (console d'administration) ─────────────

  @override
  Future<List<LocalSalle>> lireLocaux() async {
    final lignes = await (await _base).query('locaux', orderBy: 'nom');
    return [for (final ligne in lignes) LocalSalle.fromMap(ligne)];
  }

  @override
  Future<void> ecrireLocaux(List<LocalSalle> locaux) async {
    final db = await _base;
    await db.transaction((txn) async {
      await txn.delete('locaux');
      for (final local in locaux) {
        await txn.insert('locaux', {
          'nom': local.nom,
          'batiment': local.batiment,
          'etage': local.etage,
          'capacite': local.capacite,
          'bloc': local.bloc,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  @override
  Future<List<EntreeJournal>> lireJournal() async {
    final lignes = await (await _base).query(
      'journal',
      orderBy: 'rang DESC',
      limit: 100,
    );
    return [for (final ligne in lignes) EntreeJournal.fromMap(ligne)];
  }

  @override
  Future<void> ecrireJournal(List<EntreeJournal> journal) async {
    final db = await _base;
    await db.transaction((txn) async {
      await txn.delete('journal');
      for (final entree in journal) {
        await txn.insert('journal', {
          'action': entree.action,
          'cible': entree.cible,
          'date': entree.date.toIso8601String(),
        });
      }
    });
  }
}
