import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabaseService {
  // Áp dụng Singleton pattern để chỉ tạo 1 instance kết nối DB
  static final LocalDatabaseService _instance = LocalDatabaseService._internal();
  factory LocalDatabaseService() => _instance;
  LocalDatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kitchen_search.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Tạo bảng Tủ lạnh
    await db.execute('''
      CREATE TABLE pantry (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ingredient_name TEXT NOT NULL UNIQUE,
        category TEXT
      )
    ''');

    // Tạo bảng Món ăn yêu thích
    await db.execute('''
      CREATE TABLE favorites (
        recipe_id TEXT PRIMARY KEY
      )
    ''');
  }

  // --- QUẢN LÝ TỦ LẠNH ---

  Future<void> addIngredient(String name, {String category = 'Khác'}) async {
    final db = await database;
    await db.insert(
      'pantry', 
      {'ingredient_name': name, 'category': category},
      conflictAlgorithm: ConflictAlgorithm.ignore, // Bỏ qua nếu đã tồn tại
    );
  }

  Future<void> removeIngredient(String name) async {
    final db = await database;
    await db.delete('pantry', where: 'ingredient_name = ?', whereArgs: [name]);
  }

  Future<List<String>> getMyPantry() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('pantry');
    return List.generate(maps.length, (i) => maps[i]['ingredient_name'] as String);
  }

  Future<void> clearPantry() async {
    final db = await database;
    await db.delete('pantry');
  }

  // --- QUẢN LÝ YÊU THÍCH ---

  Future<void> toggleFavorite(String recipeId) async {
    final db = await database;
    final exists = await db.query('favorites', where: 'recipe_id = ?', whereArgs: [recipeId]);
    
    if (exists.isEmpty) {
      await db.insert('favorites', {'recipe_id': recipeId});
    } else {
      await db.delete('favorites', where: 'recipe_id = ?', whereArgs: [recipeId]);
    }
  }

  Future<List<String>> getFavorites() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('favorites');
    return List.generate(maps.length, (i) => maps[i]['recipe_id'] as String);
  }
}