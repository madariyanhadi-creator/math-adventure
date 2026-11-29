import 'package:sqflite/sqflite.dart';

import '../domain/adaptive.dart';
import '../domain/models.dart';
import '../domain/session.dart';

class ChildProfile {
  final int id;
  final String nickname;
  final String avatarId; // 'boy' atau 'girl'
  final DateTime createdAt;
  const ChildProfile(this.id, this.nickname, this.avatarId, this.createdAt);
}

class RewardRecord {
  final int levelId;
  final String stickerId;
  final DateTime unlockedAt;
  const RewardRecord(this.levelId, this.stickerId, this.unlockedAt);
}

class CertificateRecord {
  final DateTime completionDate;
  final String displayedName;
  const CertificateRecord(this.completionDate, this.displayedName);
}

class AppSettings {
  final bool music;
  final bool sfx;
  final bool voice;
  final bool onboardingDone;
  final bool halfwayShown;
  const AppSettings({
    this.music = true,
    this.sfx = true,
    this.voice = true,
    this.onboardingDone = false,
    this.halfwayShown = false,
  });

  AppSettings copyWith({bool? music, bool? sfx, bool? voice, bool? onboardingDone, bool? halfwayShown}) =>
      AppSettings(
        music: music ?? this.music,
        sfx: sfx ?? this.sfx,
        voice: voice ?? this.voice,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        halfwayShown: halfwayShown ?? this.halfwayShown,
      );
}

/// Semua baca-tulis progres anak lewat kelas ini.
class ProgressRepository {
  final Database db;
  ProgressRepository(this.db);

  static String _now() => DateTime.now().toIso8601String();

  // ---------- profil ----------

  Future<ChildProfile?> loadProfile() async {
    final rows = await db.query('child_profiles', orderBy: 'id', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ChildProfile(r['id'] as int, r['nickname'] as String, r['avatar_id'] as String,
        DateTime.parse(r['created_at'] as String));
  }

  Future<ChildProfile> saveProfile(String nickname, String avatarId) async {
    final existing = await loadProfile();
    if (existing != null) {
      await db.update('child_profiles', {'nickname': nickname, 'avatar_id': avatarId},
          where: 'id = ?', whereArgs: [existing.id]);
      return ChildProfile(existing.id, nickname, avatarId, existing.createdAt);
    }
    final now = DateTime.now();
    final id = await db.insert('child_profiles',
        {'nickname': nickname, 'avatar_id': avatarId, 'created_at': now.toIso8601String()});
    return ChildProfile(id, nickname, avatarId, now);
  }

  // ---------- level dan hadiah ----------

  Future<Set<int>> loadCompletedLevels(int childId) async {
    final rows = await db.query('level_progress',
        columns: ['level_id'], where: 'child_id = ? AND completed = 1', whereArgs: [childId]);
    return {for (final r in rows) r['level_id'] as int};
  }

  Future<List<RewardRecord>> loadRewards(int childId) async {
    final rows = await db.query('rewards', where: 'child_id = ?', whereArgs: [childId], orderBy: 'level_id');
    return [
      for (final r in rows)
        RewardRecord(r['level_id'] as int, r['sticker_id'] as String, DateTime.parse(r['unlocked_at'] as String)),
    ];
  }

  /// Menyimpan level selesai, hadiah, dan sertifikat dalam satu transaksi.
  /// Mengembalikan true bila level ini baru pertama kali selesai (hadiah baru).
  Future<bool> completeLevel({
    required int childId,
    required int levelId,
    required int slotsCorrect,
    required String stickerId,
    required String displayedName,
    required int totalLevels,
  }) async {
    return db.transaction((txn) async {
      final now = _now();
      final prev = await txn.query('level_progress',
          where: 'child_id = ? AND level_id = ?', whereArgs: [childId, levelId]);
      final wasCompleted = prev.isNotEmpty && prev.first['completed'] == 1;
      final best = prev.isEmpty ? 0 : prev.first['best_correct'] as int;
      await txn.insert(
        'level_progress',
        {
          'child_id': childId,
          'level_id': levelId,
          'completed': 1,
          'best_correct': slotsCorrect > best ? slotsCorrect : best,
          'completed_at': wasCompleted ? prev.first['completed_at'] : now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (!wasCompleted) {
        await txn.insert(
          'rewards',
          {
            'child_id': childId,
            'level_id': levelId,
            'stamp_id': 'stamp_$levelId',
            'sticker_id': stickerId,
            'unlocked_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      final done = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM level_progress WHERE child_id = ? AND completed = 1', [childId])) ??
          0;
      if (done >= totalLevels) {
        await txn.insert(
          'certificates',
          {
            'child_id': childId,
            'completion_date': now,
            'displayed_name': displayedName,
            'certificate_status': 'unlocked',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      return !wasCompleted;
    });
  }

  Future<CertificateRecord?> loadCertificate(int childId) async {
    final rows = await db.query('certificates', where: 'child_id = ?', whereArgs: [childId]);
    if (rows.isEmpty) return null;
    return CertificateRecord(
        DateTime.parse(rows.first['completion_date'] as String), rows.first['displayed_name'] as String);
  }

  Future<void> updateCertificateName(int childId, String name) =>
      db.update('certificates', {'displayed_name': name}, where: 'child_id = ?', whereArgs: [childId]);

  // ---------- jawaban dan mastery ----------

  Future<void> logAnswer(int childId, String sessionId, AnswerLog log) => db.insert('answer_history', {
        'child_id': childId,
        'session_id': sessionId,
        'question_id': log.questionId,
        'template_id': log.templateId,
        'topic': log.topic,
        'difficulty': log.difficulty.name,
        'is_correct': log.isCorrect ? 1 : 0,
        'attempt_number': log.attempt,
        'hint_used': log.hintUsed ? 1 : 0,
        'is_remedial': log.isRemedial ? 1 : 0,
        'answered_at': _now(),
      });

  Future<Map<String, TopicMastery>> loadMastery(int childId) async {
    final rows = await db.query('learning_mastery', where: 'child_id = ?', whereArgs: [childId]);
    return {
      for (final r in rows)
        r['topic'] as String: TopicMastery(
          topic: r['topic'] as String,
          difficulty: Difficulty.parse(r['current_difficulty'] as String),
          status: MasteryStatus.values.firstWhere((s) => s.name == r['mastery_status'],
              orElse: () => MasteryStatus.notStarted),
          window: TopicMastery.parseWindow(r['recent_window'] as String),
        ),
    };
  }

  Future<void> saveMastery(int childId, TopicMastery m) => db.insert(
        'learning_mastery',
        {
          'child_id': childId,
          'topic': m.topic,
          'mastery_status': m.status.name,
          'current_difficulty': m.difficulty.name,
          'recent_window': m.windowJson(),
          'updated_at': _now(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// Topik dengan banyak jawaban dibantu atau belum berhasil di 10 jawaban terakhir.
  Future<Map<String, int>> assistedCountsByTopic(int childId) async {
    final rows = await db.rawQuery('''
      SELECT topic, SUM(CASE WHEN hint_used = 1 OR is_correct = 0 THEN 1 ELSE 0 END) AS assisted
      FROM (SELECT * FROM answer_history WHERE child_id = ? ORDER BY id DESC LIMIT 40)
      GROUP BY topic''', [childId]);
    return {for (final r in rows) r['topic'] as String: (r['assisted'] as num?)?.toInt() ?? 0};
  }

  // ---------- durasi bermain ----------

  Future<int> startPlaySession(int childId, int? levelId) =>
      db.insert('play_sessions', {'child_id': childId, 'level_id': levelId, 'started_at': _now()});

  Future<void> endPlaySession(int id) =>
      db.update('play_sessions', {'ended_at': _now()}, where: 'id = ?', whereArgs: [id]);

  /// Menit bermain per hari untuk 7 hari terakhir, indeks 0 = 6 hari lalu, 6 = hari ini.
  Future<List<int>> minutesLast7Days(int childId) async {
    final rows = await db.query('play_sessions',
        where: 'child_id = ? AND ended_at IS NOT NULL', whereArgs: [childId]);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));
    final mins = List<int>.filled(7, 0);
    for (final r in rows) {
      final s = DateTime.parse(r['started_at'] as String);
      final e = DateTime.parse(r['ended_at'] as String);
      final idx = DateTime(s.year, s.month, s.day).difference(start).inDays;
      if (idx >= 0 && idx < 7) mins[idx] += e.difference(s).inMinutes;
    }
    return mins;
  }

  // ---------- pengaturan ----------

  Future<AppSettings> loadSettings() async {
    final rows = await db.query('settings');
    final m = {for (final r in rows) r['key'] as String: r['value'] as String};
    bool b(String k, bool d) => m.containsKey(k) ? m[k] == '1' : d;
    return AppSettings(
      music: b('music', true),
      sfx: b('sfx', true),
      voice: b('voice', true),
      onboardingDone: b('onboarding_done', false),
      halfwayShown: b('halfway_shown', false),
    );
  }

  Future<void> saveSettings(AppSettings s) async {
    final batch = db.batch();
    void put(String k, bool v) => batch.insert('settings', {'key': k, 'value': v ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace);
    put('music', s.music);
    put('sfx', s.sfx);
    put('voice', s.voice);
    put('onboarding_done', s.onboardingDone);
    put('halfway_shown', s.halfwayShown);
    await batch.commit(noResult: true);
  }

  /// Menghapus semua progres anak. Pengaturan suara tetap disimpan.
  Future<void> resetProgress(int childId) async {
    await db.transaction((txn) async {
      for (final table in [
        'level_progress', 'answer_history', 'learning_mastery', 'rewards', 'certificates', 'play_sessions',
      ]) {
        await txn.delete(table, where: 'child_id = ?', whereArgs: [childId]);
      }
      await txn.delete('settings', where: 'key = ?', whereArgs: ['halfway_shown']);
    });
  }
}
