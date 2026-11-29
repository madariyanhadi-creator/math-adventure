import 'package:flutter_test/flutter_test.dart';
import 'package:math_adventure/domain/adaptive.dart';
import 'package:math_adventure/domain/models.dart';

/// Tabel kasus untuk aturan adaptif PRD bagian 7.
void main() {
  const engine = AdaptiveEngine();
  const topic = Topics.counting;

  TopicMastery run(List<Outcome> outcomes,
      {Difficulty start = Difficulty.easy, String Function(int i)? session}) {
    var m = TopicMastery(topic: topic, difficulty: start);
    for (var i = 0; i < outcomes.length; i++) {
      m = engine.record(m, AttemptRecord(outcomes[i], m.difficulty, session?.call(i) ?? 's1')).mastery;
    }
    return m;
  }

  group('Aturan 1: dua jawaban mandiri berturut-turut menaikkan satu tingkat', () {
    test('easy -> medium setelah 2 mandiri', () {
      expect(run([Outcome.independent, Outcome.independent]).difficulty, Difficulty.medium);
    });
    test('satu mandiri belum cukup', () {
      expect(run([Outcome.independent]).difficulty, Difficulty.easy);
    });
    test('jawaban dibantu tidak dihitung sebagai mandiri', () {
      expect(run([Outcome.independent, Outcome.assisted]).difficulty, Difficulty.easy);
    });
  });

  group('Aturan 6: tidak pernah melompat dua tingkat', () {
    test('tiga mandiri tetap hanya naik satu', () {
      expect(run([Outcome.independent, Outcome.independent, Outcome.independent]).difficulty, Difficulty.medium);
    });
    test('empat mandiri: easy -> medium -> advanced, satu langkah tiap dua jawaban', () {
      expect(run(List.filled(4, Outcome.independent)).difficulty, Difficulty.advanced);
    });
    test('advanced adalah batas atas', () {
      expect(run(List.filled(8, Outcome.independent)).difficulty, Difficulty.advanced);
    });
  });

  group('Aturan 4: kesulitan berulang menurunkan satu tingkat', () {
    test('medium -> easy setelah 2 jawaban dibantu', () {
      expect(run([Outcome.assisted, Outcome.assisted], start: Difficulty.medium).difficulty, Difficulty.easy);
    });
    test('easy adalah batas bawah', () {
      expect(run([Outcome.unsolved, Outcome.unsolved, Outcome.unsolved]).difficulty, Difficulty.easy);
    });
    test('jawaban belum berhasil meminta soal remedial', () {
      final d = engine.record(const TopicMastery(topic: topic), const AttemptRecord(Outcome.unsolved, Difficulty.easy, 's1'));
      expect(d.remedialNext, isTrue);
      expect(d.reason, DecisionReason.unsolvedRemedial);
    });
  });

  group('Status mastery', () {
    test('tanpa jawaban = Not Started', () {
      expect(engine.statusFor(const [], MasteryStatus.notStarted), MasteryStatus.notStarted);
    });
    test('satu jawaban benar tidak pernah menjadi Mastered', () {
      expect(run([Outcome.independent]).status, MasteryStatus.learning);
    });
    test('3 dari 5 benar = Practicing', () {
      expect(
        run([Outcome.assisted, Outcome.unsolved, Outcome.assisted, Outcome.unsolved, Outcome.independent]).status,
        MasteryStatus.practicing,
      );
    });
    test('5 mandiri dalam 1 sesi belum Mastered (butuh 2 sesi)', () {
      expect(run(List.filled(5, Outcome.independent)).status, isNot(MasteryStatus.mastered));
    });
    test('5 mandiri di 2 sesi, sebagian di medium ke atas = Mastered', () {
      final m = run(List.filled(5, Outcome.independent), session: (i) => i < 3 ? 's1' : 's2');
      expect(m.status, MasteryStatus.mastered);
    });
    test('Mastered turun bila jawaban mandiri tinggal di bawah 3', () {
      var m = run(List.filled(5, Outcome.independent), session: (i) => i < 3 ? 's1' : 's2');
      for (var i = 0; i < 3; i++) {
        m = engine.record(m, AttemptRecord(Outcome.assisted, m.difficulty, 's3')).mastery;
      }
      expect(m.status, isNot(MasteryStatus.mastered));
    });
    test('rolling window hanya menyimpan 5 jawaban terakhir', () {
      expect(run(List.filled(9, Outcome.assisted)).window.length, AdaptiveConfig.windowSize);
    });
  });

  test('window bisa disimpan dan dibaca ulang (JSON)', () {
    final m = run([Outcome.independent, Outcome.assisted, Outcome.unsolved]);
    final back = TopicMastery.parseWindow(m.windowJson());
    expect(back.map((w) => w.outcome), m.window.map((w) => w.outcome));
    expect(back.map((w) => w.difficulty), m.window.map((w) => w.difficulty));
  });
}
