import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/meal.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'keto_diary.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE meals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        image_path TEXT NOT NULL,
        meal_time TEXT NOT NULL,
        description TEXT NOT NULL,
        calories REAL,
        protein REAL,
        carbs REAL,
        fat REAL,
        fiber REAL
      )
    ''');
  }

  /// Insert a new meal and return its generated id.
  Future<int> insertMeal(Meal meal) async {
    final db = await database;
    return db.insert(
      'meals',
      meal.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Load all meals whose meal_time falls on [date] (local time).
  Future<List<Meal>> getMealsForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    final rows = await db.query(
      'meals',
      where: 'meal_time >= ? AND meal_time < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'meal_time ASC',
    );

    return rows.map(Meal.fromMap).toList();
  }

  /// Load every meal in the database ordered newest first.
  Future<List<Meal>> getAllMeals() async {
    final db = await database;
    final rows = await db.query('meals', orderBy: 'meal_time DESC');
    return rows.map(Meal.fromMap).toList();
  }

  /// Overwrite the nutrition columns for an existing meal row.
  Future<void> updateMealNutrition(int id, Nutrition nutrition) async {
    final db = await database;
    await db.update(
      'meals',
      nutrition.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update time and description of an existing meal.
  Future<void> updateMealDetails(
      int id, DateTime mealTime, String description) async {
    final db = await database;
    await db.update(
      'meals',
      {
        'meal_time': mealTime.toIso8601String(),
        'description': description,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a meal by id.
  Future<void> deleteMeal(int id) async {
    final db = await database;
    await db.delete('meals', where: 'id = ?', whereArgs: [id]);
  }

  /// Close the database (useful for testing).
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
