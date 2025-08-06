import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class HabitDatabase {
  static final HabitDatabase _instance = HabitDatabase._();
  static Database? _db;

  HabitDatabase._();

  factory HabitDatabase() => _instance;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'habits.db');

    var db = await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE bad_habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            icon TEXT,
            color TEXT,
            notes TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE habit_instances (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            habit_id INTEGER NOT NULL,
            timestamp TEXT NOT NULL,
            note TEXT,
            FOREIGN KEY(habit_id) REFERENCES bad_habits(id) ON DELETE CASCADE
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
          ALTER TABLE bad_habits
          ADD COLUMN notes TEXT
        ''');
        }
      },
    );
    return db;
  }

  Future close() async {
    final database = await db;
    await database.close();
  }

  Future<String> exportData() async {
    final habits = await getAllHabits();
    final List<Map<String, dynamic>> payload = [];

    for (final habit in habits) {
      final instances = await getInstancesForHabit(habit.id!);
      payload.add({
        'habit': habit.toMap(),
        'instances': instances.map((i) => i.toMap()).toList(),
      });
    }

    final result = {
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'data': payload,
    };

    return jsonEncode(result);
  }

  /// Deletes all habits and all their instances.
  Future<void> eraseAllData() async {
    final dbClient = await db;
    await dbClient.transaction((txn) async {
      // instances reference habits with FK CASCADE, but we'll clear both to be sure
      await txn.delete('habit_instances');
      await txn.delete('bad_habits');
    });
  }
}

class BadHabit {
  final int? id;
  final String name;
  final String? icon;
  final String? color;
  final String? notes;
  final DateTime createdAt;

  BadHabit({
    this.id,
    required this.name,
    this.icon,
    this.color,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'notes': notes,
    'created_at': createdAt.toIso8601String(),
  };

  factory BadHabit.fromMap(Map<String, dynamic> m) => BadHabit(
    id: m['id'] as int?,
    name: m['name'] as String,
    icon: m['icon'] as String?,
    color: m['color'] as String?,
    notes: m['notes'] as String?,
    createdAt: DateTime.parse(m['created_at'] as String),
  );
}

class HabitInstance {
  final int? id;
  final int habitId;
  final DateTime timestamp;
  final String? note;

  HabitInstance({
    this.id,
    required this.habitId,
    DateTime? timestamp,
    this.note,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'habit_id': habitId,
    'timestamp': timestamp.toIso8601String(),
    'note': note,
  };

  factory HabitInstance.fromMap(Map<String, dynamic> m) => HabitInstance(
    id: m['id'] as int?,
    habitId: m['habit_id'] as int,
    timestamp: DateTime.parse(m['timestamp'] as String),
    note: m['note'] as String?,
  );
}

extension HabitDao on HabitDatabase {
  Future<int> insertHabit(BadHabit habit) async {
    final dbClient = await db;
    return await dbClient.insert(
      'bad_habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateHabitNotes(int habitId, String notes, String color) async {
    final dbClient = await db;
    return await dbClient.update(
      'bad_habits',
      {'notes': notes, 'color': color},
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<List<BadHabit>> getAllHabits() async {
    final dbClient = await db;
    final rows = await dbClient.query('bad_habits', orderBy: 'created_at DESC');
    return rows.map((r) => BadHabit.fromMap(r)).toList();
  }

  Future<int> deleteHabit(int id) async {
    final dbClient = await db;
    return await dbClient.delete(
      'bad_habits',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> insertInstance(HabitInstance instance) async {
    final dbClient = await db;
    return await dbClient.insert(
      'habit_instances',
      instance.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HabitInstance>> getInstancesForHabit(int habitId) async {
    final dbClient = await db;
    final rows = await dbClient.query(
      'habit_instances',
      where: 'habit_id = ?',
      whereArgs: [habitId],
      orderBy: 'timestamp DESC',
    );
    return rows.map((r) => HabitInstance.fromMap(r)).toList();
  }

  Future<int> deleteInstance(int id) async {
    final dbClient = await db;
    return await dbClient.delete(
      'habit_instances',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
