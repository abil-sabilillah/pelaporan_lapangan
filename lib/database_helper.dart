import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('laporan_lapangan.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE laporan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        deskripsi TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        fotoPath TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertLaporan(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('laporan', row);
  }

  Future<List<Map<String, dynamic>>> fetchAllLaporan() async {
    final db = await instance.database;
    return await db.query('laporan', orderBy: 'id DESC');
  }
}