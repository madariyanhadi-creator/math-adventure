import 'package:flutter_test/flutter_test.dart';
import 'package:math_adventure/domain/adaptive.dart';
import 'package:math_adventure/domain/models.dart';
import 'package:math_adventure/domain/session.dart';

import 'helpers.dart';

void main() {
  final content = loadContent();

  LevelSession make(int level, {Map<String, TopicMastery> mastery = const {}, int seed = 1, List<AnswerLog>? logs}) =>
      LevelSession(
        level: content.level(level),
        templatesByLevel: content.templatesByLevel,
        initialMastery: mastery,
        sessionId: 'test',
        seed: seed,
        onAnswer: logs?.add,
      );

  test('anak yang selalu benar menyelesaikan level dalam 5 soal', () {
    final s = make(1);
    var asked = 0;
    while (!s.isFinished) {
      final r = s.submit(correctPayload(s.current));
      expect(r.feedback, AnswerFeedback.correct);
      expect(r.outcome, Outcome.independent);
      asked++;
      s.advance();
    }
    expect(asked, 5);
    expect(s.isCompleted, isTrue);
    expect(s.slotsCorrect, 5);
  });

  test('jawaban mandiri berturut-turut menaikkan kesulitan topik', () {
    final s = make(2);
    while (!s.isFinished) {
      s.submit(correctPayload(s.current));
      s.advance();
    }
    expect(s.masteryOf(Topics.counting).difficulty, isNot(Difficulty.easy));
  });

  test('alur salah: coba lagi, lalu hint, lalu demo', () {
    final s = make(3);
    expect(s.submit(wrongPayload(s.current)).feedback, AnswerFeedback.retry);
    expect(s.submit(wrongPayload(s.current)).feedback, AnswerFeedback.retryWithHint);
    final r = s.submit(wrongPayload(s.current));
    expect(r.feedback, AnswerFeedback.demo);
    expect(r.outcome, Outcome.unsolved);
    expect(s.slotIndex, 1);
    expect(s.slotsCorrect, 0);
  });

  test('benar setelah hint dicatat sebagai dibantu, tetap dihitung untuk menyelesaikan level', () {
    final s = make(4);
    s.requestHint();
    final r = s.submit(correctPayload(s.current));
    expect(r.outcome, Outcome.assisted);
    expect(s.slotsCorrect, 1);
  });

  test('setelah belum berhasil muncul soal remedial yang lebih mudah dan tidak dihitung sebagai slot', () {
    final s = make(5, mastery: {Topics.addition: const TopicMastery(topic: Topics.addition, difficulty: Difficulty.medium)});
    for (var i = 0; i < 3; i++) {
      s.submit(wrongPayload(s.current));
    }
    final q = s.advance()!;
    expect(q.isRemedial, isTrue);
    expect(q.difficulty, Difficulty.easy);
    s.submit(correctPayload(q));
    expect(s.slotIndex, 1, reason: 'soal remedial tidak menambah slot');
  });

  test('soal remedial dibatasi 3 per sesi', () {
    final s = make(6);
    while (!s.isFinished) {
      for (var i = 0; i < 3; i++) {
        s.submit(wrongPayload(s.current));
      }
      s.advance();
    }
    expect(s.remedialCount, lessThanOrEqualTo(SessionConfig.maxRemedial));
    expect(s.isCompleted, isFalse);
  });

  test('3 dari 5 benar belum menyelesaikan level; 4 dari 5 sudah', () {
    for (final correct in [3, 4]) {
      final s = make(7, seed: correct);
      var slot = 0;
      while (!s.isFinished) {
        final wasRemedial = s.current.isRemedial;
        if (!wasRemedial && slot >= correct) {
          for (var i = 0; i < 3; i++) {
            s.submit(wrongPayload(s.current));
          }
        } else {
          s.submit(correctPayload(s.current));
        }
        if (!wasRemedial) slot++;
        s.advance();
      }
      expect(s.isCompleted, correct >= 4, reason: '$correct benar');
    }
  });

  test('level 9 dan 10 menarik soal dari berbagai topik', () {
    final topics = <String>{};
    for (var seed = 0; seed < 20; seed++) {
      final s = make(9, seed: seed);
      while (!s.isFinished) {
        topics.add(s.current.topic);
        s.submit(correctPayload(s.current));
        s.advance();
      }
    }
    expect(topics.length, greaterThanOrEqualTo(6));
  });

  test('setiap jawaban dicatat untuk riwayat', () {
    final logs = <AnswerLog>[];
    final s = make(8, logs: logs);
    s.submit(wrongPayload(s.current));
    s.submit(correctPayload(s.current));
    expect(logs.length, 2);
    expect(logs.first.isCorrect, isFalse);
    expect(logs.last.attempt, 2);
  });
}
