import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/lectura_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'lecturas.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE lecturas(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        temperatura REAL NOT NULL,
        humedad REAL NOT NULL,
        fecha TEXT NOT NULL
      )
    ''');
  }

  // Insertar una lectura
  Future<void> insertLectura(Lectura lectura) async {
    final db = await database;
    await db.insert(
      'lecturas',
      lectura.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    print('Lectura guardada: ${lectura.temperatura}°C, ${lectura.humedad}%');
  }

  // Obtener todas las lecturas
  Future<List<Lectura>> getLecturas() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'lecturas',
      orderBy: 'fecha DESC',
      limit: 50, // Solo las últimas 50 lecturas
    );
    return List.generate(maps.length, (i) {
      return Lectura.fromMap(maps[i]);
    });
  }

  // Obtener lecturas de las últimas 24 horas
  Future<List<Lectura>> getLecturasUltimas24Horas() async {
    final db = await database;
    final hace24Horas = DateTime.now().subtract(const Duration(hours: 24));

    final List<Map<String, dynamic>> maps = await db.query(
      'lecturas',
      where: 'fecha >= ?',
      whereArgs: [hace24Horas.toIso8601String()],
      orderBy: 'fecha ASC',
    );

    return List.generate(maps.length, (i) {
      return Lectura.fromMap(maps[i]);
    });
  }

  // Eliminar lecturas antiguas (opcional)
  Future<void> eliminarLecturasAntiguas() async {
    final db = await database;
    final hace7Dias = DateTime.now().subtract(const Duration(days: 7));

    await db.delete(
      'lecturas',
      where: 'fecha < ?',
      whereArgs: [hace7Dias.toIso8601String()],
    );
  }
}