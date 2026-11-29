import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:math_adventure/data/database.dart';
import 'package:math_adventure/data/progress_repository.dart';
import 'package:math_adventure/domain/adaptive.dart';
import 'package:math_adventure/domain/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late ProgressRepository repo;
  late int child;

  setUp(() async {
    // File baru per tes, supaya data tidak bocor antar tes.
    final dir = Directory.systemTemp.createTempSync('math_adventure_test');
    final db = await AppDatabase.open(path: '${dir.path}/test.db', factory: databaseFactoryFfi);
    repo = ProgressRepository(db);
    child = (await repo.saveProfile('Adik', 'boy')).id;
  });

  Future<bool> complete(int level) => repo.completeLevel(
      childId: child, levelId: level, slotsCorrect: 5, stickerId: 's$level.png', displayedName: 'Adik', totalLevels: 10);

  test('profil tersimpan dan bisa diubah', () async {
    expect((await repo.loadProfile())!.nickname, 'Adik');
    await repo.saveProfile('Kakak', 'girl');
    final p = await repo.loadProfile();
    expect(p!.nickname, 'Kakak');
    expect(p.avatarId, 'girl');
  });

  test('menyelesaikan level memberi hadiah sekali saja', () async {
    expect(await complete(1), isTrue);
    expect(await complete(1), isFalse);
    expect((await repo.loadRewards(child)).length, 1);
    expect(await repo.loadCompletedLevels(child), {1});
  });

  test('sertifikat terbuka setelah 10 level', () async {
    for (var i = 1; i <= 9; i++) {
      await complete(i);
    }
    expect(await repo.loadCertificate(child), isNull);
    await complete(10);
    expect((await repo.loadCertificate(child))!.displayedName, 'Adik');
  });

  test('mastery tersimpan lengkap dengan rolling window', () async {
    const m = TopicMastery(
      topic: Topics.counting,
      difficulty: Difficulty.medium,
      status: MasteryStatus.practicing,
      window: [AttemptRecord(Outcome.independent, Difficulty.easy, 's1')],
    );
    await repo.saveMastery(child, m);
    final back = (await repo.loadMastery(child))[Topics.counting]!;
    expect(back.difficulty, Difficulty.medium);
    expect(back.status, MasteryStatus.practicing);
    expect(back.window.single.outcome, Outcome.independent);
  });

  test('reset menghapus progres tapi profil dan pengaturan suara tetap', () async {
    await complete(1);
    await repo.saveSettings(const AppSettings(voice: false, halfwayShown: true, onboardingDone: true));
    await repo.resetProgress(child);
    expect(await repo.loadCompletedLevels(child), isEmpty);
    expect(await repo.loadRewards(child), isEmpty);
    expect(await repo.loadProfile(), isNotNull);
    final s = await repo.loadSettings();
    expect(s.voice, isFalse);
    expect(s.halfwayShown, isFalse);
  });
}
