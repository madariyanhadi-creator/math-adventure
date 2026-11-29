import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Skema SQLite lokal. Semua data tinggal di tablet, tidak ada yang dikirim ke internet.
class AppDatabase {
  static const version = 1;

  static Future<Database> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'math_adventure.db');
    return f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, v) => createSchema(db),
        onUpgrade: (db, from, to) async {
          // Migrasi bernomor ditambahkan di sini. Progres anak tidak boleh hilang.
        },
      ),
    );
  }

  static Future<void> createSchema(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE child_profiles(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nickname TEXT NOT NULL,
        avatar_id TEXT NOT NULL,
        created_at TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE level_progress(
        child_id INTEGER NOT NULL,
        level_id INTEGER NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0,
        best_correct INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        PRIMARY KEY(child_id, level_id)
      )''');
    batch.execute('''
      CREATE TABLE answer_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL,
        session_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        template_id TEXT NOT NULL,
        topic TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        attempt_number INTEGER NOT NULL,
        hint_used INTEGER NOT NULL,
        is_remedial INTEGER NOT NULL,
        answered_at TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE learning_mastery(
        child_id INTEGER NOT NULL,
        topic TEXT NOT NULL,
        mastery_status TEXT NOT NULL,
        current_difficulty TEXT NOT NULL,
        recent_window TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY(child_id, topic)
      )''');
    batch.execute('''
      CREATE TABLE rewards(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL,
        level_id INTEGER NOT NULL,
        stamp_id TEXT NOT NULL,
        sticker_id TEXT NOT NULL,
        unlocked_at TEXT NOT NULL,
        UNIQUE(child_id, level_id)
      )''');
    batch.execute('''
      CREATE TABLE certificates(
        child_id INTEGER PRIMARY KEY,
        completion_date TEXT NOT NULL,
        displayed_name TEXT NOT NULL,
        certificate_status TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE play_sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL,
        level_id INTEGER,
        started_at TEXT NOT NULL,
        ended_at TEXT
      )''');
    batch.execute('''
      CREATE TABLE settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
    batch.execute('CREATE INDEX idx_answer_child ON answer_history(child_id, topic)');
    await batch.commit(noResult: true);
  }
}
