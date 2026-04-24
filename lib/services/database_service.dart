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
      version: 2,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE meals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        image_path TEXT,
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Recreate table to drop the NOT NULL constraint on image_path
      await db.execute('''
        CREATE TABLE meals_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          image_path TEXT,
          meal_time TEXT NOT NULL,
          description TEXT NOT NULL,
          calories REAL,
          protein REAL,
          carbs REAL,
          fat REAL,
          fiber REAL
        )
      ''');
      await db.execute(
          'INSERT INTO meals_new SELECT id, image_path, meal_time, description, calories, protein, carbs, fat, fiber FROM meals');
      await db.execute('DROP TABLE meals');
      await db.execute('ALTER TABLE meals_new RENAME TO meals');
    }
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

  /// Returns the total number of meals ever saved across all dates.
  Future<int> getTotalMealCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM meals');
    return (result.first['count'] as int?) ?? 0;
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

  /// Return the relative image paths for meals older than [cutoff] that still
  /// have an image stored, so the caller can delete the actual files.
  Future<List<String>> getImagePathsOlderThan(DateTime cutoff) async {
    final db = await database;
    final rows = await db.query(
      'meals',
      columns: ['image_path'],
      where: 'meal_time < ? AND image_path IS NOT NULL',
      whereArgs: [cutoff.toIso8601String()],
    );
    return rows
        .map((r) => r['image_path'] as String)
        .where((p) => p.isNotEmpty)
        .toList();
  }

  /// Clear the image_path column for meals older than [cutoff].
  Future<void> clearImagePathsOlderThan(DateTime cutoff) async {
    final db = await database;
    await db.update(
      'meals',
      {'image_path': null},
      where: 'meal_time < ? AND image_path IS NOT NULL',
      whereArgs: [cutoff.toIso8601String()],
    );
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
