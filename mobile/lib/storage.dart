import 'package:sqflite/sqflite.dart';

class Experiments {
  late final database = openDatabase(
    'heplab.db',
    version: 1,
    onCreate: (db, _) => db.execute(
      'CREATE TABLE runs (id INTEGER PRIMARY KEY, created TEXT NOT NULL, payload TEXT NOT NULL)',
    ),
  );

  Future<Set<String>> completed() async {
    final db = await database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS lessons (id TEXT PRIMARY KEY)',
    );
    return (await db.query('lessons')).map((r) => r['id'] as String).toSet();
  }

  Future<Set<int>> studyDays() async {
    final db = await database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS study_days (day INTEGER PRIMARY KEY)',
    );
    return (await db.query('study_days')).map((r) => r['day'] as int).toSet();
  }

  Future<void> complete(String id) async {
    final today = dayNumber(DateTime.now());
    await (await database).transaction((txn) async {
      await txn.insert('lessons', {
        'id': id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.insert('study_days', {
        'day': today,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
  }

  Future<void> save(String payload) async {
    await (await database).insert('runs', {
      'created': DateTime.now().toUtc().toIso8601String(),
      'payload': payload,
    });
  }

  Future<List<Map<String, Object?>>> list() async =>
      (await database).query('runs', orderBy: 'id DESC', limit: 100);
}

int dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;
int streak(Set<int> days, int today) {
  var day = days.contains(today) ? today : today - 1;
  var n = 0;
  while (days.contains(day)) {
    day--;
    n++;
  }
  return n;
}
