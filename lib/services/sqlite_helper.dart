import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/incident.dart';

class SqliteHelper {
  static final SqliteHelper _instance = SqliteHelper._internal();
  factory SqliteHelper() => _instance;
  SqliteHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'khulna_emergencies.db');

    return await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS incidents (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT,
          description TEXT,
          userId TEXT,
          timestamp INTEGER,
          lat REAL,
          lng REAL,
          imageUrl TEXT
        )
      ''');
    });
  }

  Future<int> insertIncident(Incident incident) async {
    final db = await database;
    return await db.insert('incidents', incident.toMap());
  }

  Future<List<Incident>> getIncidentsForUser(String userId) async {
    final db = await database;
    final rows = await db.query('incidents',
        where: 'userId = ?', whereArgs: [userId], orderBy: 'timestamp DESC');
    return rows.map((r) => Incident.fromMap(r)).toList();
  }

  Future<int> deleteIncident(int id) async {
    final db = await database;
    return await db.delete('incidents', where: 'id = ?', whereArgs: [id]);
  }

  Future close() async {
    final db = await database;
    return db.close();
  }
}
