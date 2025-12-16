// lib/database/sql_helper.dart
import 'package:sqflite/sqflite.dart' as sql;
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

class SqlHelper {
  static Database? _database;
  static bool _isInitializing = false;
  static bool _isClosed = false;


  static Future<Database> initDatabase() async {
    // Version simplifiée sans path.join
    final databasesPath = await sql.getDatabasesPath();
    final dbPath = '$databasesPath/suivi_bebe.db';

    debugPrint('Chemin de la base de données: $dbPath');

    return await sql.openDatabase(
      dbPath,
      version: 1,
      onCreate: _createTables,
      onOpen: (db) {
        debugPrint('Base de données ouverte');
      },
    );
  }
  static Future<Database> get database async {
    if (_database != null && !_isClosed) {
      try {
        // Vérifier si la base de données est encore ouverte
        await _database!.rawQuery('SELECT 1');
        return _database!;
      } catch (e) {
        debugPrint('Database seems closed, reinitializing...');
        _isClosed = true;
        _database = null;
      }
    }

    if (_isInitializing) {
      // Attendre si une initialisation est déjà en cours
      await Future.delayed(Duration(milliseconds: 100));
      return database;
    }

    _isInitializing = true;
    try {
      _database = await _initDatabase();
      _isClosed = false;
      return _database!;
    } finally {
      _isInitializing = false;
    }
  }


  // Initialiser la base de données
  static Future<sql.Database> _initDatabase() async {
    final databasesPath = await sql.getDatabasesPath();
    final dbPath = '$databasesPath/suivi_bebe.db';

    debugPrint('Chemin de la base de données: $dbPath');

    final db = await sql.openDatabase(
      dbPath,
      version: 1,
      onCreate: _createTables,
      onOpen: (db) {
        debugPrint('✅ Base de données ouverte');
      },
      onConfigure: (db) async {
        // Activer les clés étrangères
        await db.execute('PRAGMA foreign_keys = ON');
        debugPrint('🔑 Clés étrangères activées');
      },
    );

    // Vérifier les tables
    final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
    debugPrint('📋 Tables disponibles (${tables.length}):');
    for (var table in tables) {
      debugPrint('   - ${table['name']}');
    }

    return db;
  }



  static Future<void> _createTables(sql.Database db, int version) async {
    debugPrint('Création des tables...');

    try {
      // Table users
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Email TEXT UNIQUE NOT NULL,
          Mot_de_passe TEXT NOT NULL,
          Nom_complet TEXT NOT NULL,
          Telephone TEXT
        )
      ''');
      debugPrint('✓ Table users créée');

      // Table bebes
      await db.execute('''
        CREATE TABLE IF NOT EXISTS bebes(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Nom TEXT NOT NULL,
          Sexe TEXT CHECK(Sexe IN ('Garçon', 'Fille', 'Autre')),
          Date_naissance TEXT NOT NULL,
          Poids_naissance REAL,
          Taille_naissance REAL,
          Perimetre_cranien REAL,
          Groupe_sanguin TEXT,
          Photo TEXT,
          Notes TEXT,
          id_user INTEGER NOT NULL
        )
      ''');
      debugPrint('✓ Table bebes créée');

      // Table mesures
      await db.execute('''
        CREATE TABLE IF NOT EXISTS mesures(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Date TEXT DEFAULT CURRENT_DATE,
          Poids REAL,
          Taille REAL,
          Perimetre_cranien REAL,
          Mesure_par TEXT,
          Notes TEXT,
          id_bebe INTEGER NOT NULL
        )
      ''');
      debugPrint('✓ Table mesures créée');

      // Table vaccinations
      await db.execute('''
        CREATE TABLE IF NOT EXISTS vaccinations(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Nom_vaccin TEXT NOT NULL,
          Type TEXT CHECK(Type IN ('Obligatoire', 'Recommandé')),
          Date_prevue TEXT NOT NULL,
          Date_administree TEXT,
          Lieu TEXT,
          Medecin TEXT,
          Numero_lot TEXT,
          Statut TEXT CHECK(Statut IN ('Prévu', 'Fait', 'Manqué', 'Annulé')),
          Notes TEXT,
          id_bebe INTEGER NOT NULL
        )
      ''');
      debugPrint('✓ Table vaccinations créée');

      // Table rendez_vous
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rendez_vous(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Date TEXT NOT NULL,
          Heure TEXT NOT NULL,
          Nom_medecin TEXT,
          Specialite TEXT CHECK(Specialite IN ('Pédiatre', 'Généraliste', 'Autre')),
          Lieu TEXT,
          Motif TEXT,
          Notes TEXT,
          id_bebe INTEGER NOT NULL
        )
      ''');
      debugPrint('✓ Table rendez_vous créée');

      // Table alimentations
      await db.execute('''
        CREATE TABLE IF NOT EXISTS alimentations(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          Date TEXT NOT NULL,
          Heure TEXT NOT NULL,
          Type TEXT CHECK(Type IN ('Lait maternel', 'Artificiel', 'Solide', 'Mixte')),
          Nom_aliment TEXT,
          Quantite TEXT,
          Reaction TEXT CHECK(Reaction IN ('Bonne', 'Neutre', 'Refusé', 'Allergique')),
          Notes TEXT,
          id_bebe INTEGER NOT NULL
        )
      ''');
      debugPrint('✓ Table alimentations créée');

      debugPrint('✅ Toutes les tables ont été créées avec succès');
    } catch (e) {
      debugPrint('❌ Erreur lors de la création des tables: $e');
      rethrow;
    }
  }

  static Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  static Future<void> resetDatabase() async {
    await closeDatabase();
    final databasesPath = await sql.getDatabasesPath();
    final dbPath = '$databasesPath/suivi_bebe.db';
    await sql.deleteDatabase(dbPath);
    _database = await initDatabase();
  }

  static Future<List<Map<String, dynamic>>> checkTables() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT name FROM sqlite_master 
      WHERE type='table' 
      ORDER BY name
    ''');
  }

  static Future<bool> isDatabaseOpen() async {
    if (_database == null || _isClosed) return false;

    try {
      await _database!.rawQuery('SELECT 1');
      return true;
    } catch (e) {
      debugPrint('Database check failed: $e');
      _isClosed = true;
      return false;
    }
  }
}