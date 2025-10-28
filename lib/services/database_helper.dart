import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const _databaseName = "IvoireConstruction.db";
  static const _databaseVersion = 3; // Version finale après nos ajouts

  static const tableClients = 'clients';
  static const tableCompteurs = 'compteurs';

  // Singleton
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  _initDatabase() async {
    String path = join(await getDatabasesPath(), _databaseName);
    return await openDatabase(path,
        version: _databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade);
  }

  // Crée les tables lors de la toute première installation
  Future _onCreate(Database db, int version) async {
    await db.execute('''
          CREATE TABLE $tableClients (
            id TEXT PRIMARY KEY,
            nom TEXT NOT NULL,
            prenom TEXT,
            adresse TEXT,
            telephone TEXT,
            numCompteur TEXT NOT NULL,
            dateCreation TEXT
          )
          ''');
    
    await db.execute('''
          CREATE TABLE $tableCompteurs (
            id TEXT PRIMARY KEY,
            clientId TEXT NOT NULL,
            ancienIndex INTEGER,
            nouvelIndex INTEGER,
            dateDernierReleve TEXT,
            aSynchroniser INTEGER DEFAULT 0 
          )
          ''');
  }

  // Gère les migrations (mises à jour de la structure) de la base de données
  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE $tableCompteurs ADD COLUMN aSynchroniser INTEGER DEFAULT 0");
    }
    if (oldVersion < 3) {
      await db.execute("ALTER TABLE $tableClients ADD COLUMN dateCreation TEXT");
    }
  }

  // --- MÉTHODES DE MANIPULATION DES DONNÉES ---

  Future<void> upsertClient(Map<String, dynamic> clientData) async {
    Database db = await instance.database;
    await db.insert(tableClients, clientData,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertCompteur(Map<String, dynamic> compteurData) async {
    Database db = await instance.database;
    await db.insert(tableCompteurs, compteurData,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getClients() async {
    Database db = await instance.database;
    return await db.query(tableClients, orderBy: 'nom, prenom');
  }

  Future<Map<String, dynamic>?> getCompteur(String numCompteur) async {
    Database db = await instance.database;
    List<Map> maps = await db.query(
      tableCompteurs,
      where: 'id = ?',
      whereArgs: [numCompteur],
    );
    if (maps.isNotEmpty) {
      return maps.first as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> updateLocalReleve(String numCompteur, int nouvelIndex, int ancienIndex) async {
    Database db = await instance.database;
    await db.update(
      tableCompteurs,
      {
        'nouvelIndex': nouvelIndex,
        'ancienIndex': ancienIndex,
        'dateDernierReleve': DateTime.now().toIso8601String(),
        'aSynchroniser': 1, // Marque comme "à synchroniser"
      },
      where: 'id = ?',
      whereArgs: [numCompteur],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedReleves() async {
    Database db = await instance.database;
    return await db.query(tableCompteurs, where: 'aSynchroniser = ?', whereArgs: [1]);
  }

  Future<void> resetSyncFlag(String numCompteur) async {
    Database db = await instance.database;
    await db.update(
      tableCompteurs,
      {'aSynchroniser': 0},
      where: 'id = ?',
      whereArgs: [numCompteur],
    );
  }
}