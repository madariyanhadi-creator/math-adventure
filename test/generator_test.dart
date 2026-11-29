import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:math_adventure/domain/evaluator.dart';
import 'package:math_adventure/domain/generator.dart';
import 'package:math_adventure/domain/models.dart';

import 'helpers.dart';

void main() {
  final content = loadContent();
  const gen = QuestionGenerator();
  const eval = AnswerEvaluator();

  test('konten memuat 10 level dan level 1-8 punya template', () {
    expect(content.levels.map((l) => l.id), List.generate(10, (i) => i + 1));
    for (var i = 1; i <= 8; i++) {
      expect(content.templatesByLevel[i], isNotEmpty, reason: 'level $i');
    }
    expect(content.level(9).mixed, isTrue);
    expect(content.level(10).mixed, isTrue);
  });

  // Validator utama: setiap template x difficulty x 300 seed.
  for (final entry in content.templatesByLevel.entries) {
    for (final t in entry.value) {
      for (final d in t.params.keys) {
        test('${t.id} [${d.name}] selalu menghasilkan soal yang valid', () {
          for (var seed = 0; seed < 300; seed++) {
            final q = gen.generate(t, d, seed);
            final where = '${t.id} ${d.name} seed=$seed';

            expect(q.instruction.contains('{'), isFalse, reason: '$where: placeholder tersisa "${q.instruction}"');
            expect(q.hint.text.contains('{'), isFalse, reason: '$where: placeholder di hint');

            // Semua angka dalam rentang usia 5-6.
            final numbers = [
              ...q.options.map((o) => o.number).whereType<int>(),
              ...q.leftOptions.map((o) => o.number).whereType<int>(),
              ...q.items.map((i) => i.number).whereType<int>(),
              ...q.options.map((o) => o.group?.count).whereType<int>(),
              if (q.visual is SequenceVisual) ...(q.visual as SequenceVisual).numbers.whereType<int>(),
            ];
            for (final n in numbers) {
              expect(n, inInclusiveRange(0, 10), reason: '$where: angka $n');
            }

            // Pilihan angka tidak boleh kembar.
            final nums = q.options.map((o) => o.number).whereType<int>().toList();
            expect(nums.toSet().length, nums.length, reason: '$where: pilihan kembar $nums');

            // Jawaban benar selalu tersedia, dan jawaban keliru dinilai keliru.
            expect(eval.isCorrect(q, correctPayload(q)), isTrue, reason: '$where: jawaban benar ditolak');
            if (q.answer is! IdSetAnswer || (q.answer as IdSetAnswer).ids.isNotEmpty) {
              expect(eval.isCorrect(q, wrongPayload(q)), isFalse, reason: '$where: jawaban keliru diterima');
            }

            switch (q.answer) {
              case OptionAnswer(:final optionId):
                expect(q.options.map((o) => o.id), contains(optionId), reason: where);
                expect(q.options.length, inInclusiveRange(2, 4), reason: where);
              case CountAnswer(:final count):
                expect(count, lessThanOrEqualTo(q.items.length), reason: where);
                expect(q.items.length, lessThanOrEqualTo(12), reason: where);
              case IdSetAnswer(:final ids):
                expect(ids, isNotEmpty, reason: where);
                expect(q.items.map((i) => i.id).toSet().containsAll(ids), isTrue, reason: where);
              case OrderAnswer(:final ids):
                expect(ids.toSet(), q.items.map((i) => i.id).toSet(), reason: where);
              case PairsAnswer(:final pairs):
                expect(pairs.length, q.leftOptions.length, reason: where);
            }

            // Penjumlahan tidak lewat 10, pengurangan tidak negatif.
            final v = q.visual;
            if (v is GroupsVisual && v.operator == '+') {
              final total = v.hintGroups.fold<int>(0, (a, g) => a + g.count);
              expect(total, lessThanOrEqualTo(10), reason: where);
            }
            if (v is GroupsVisual && v.operator == '-') {
              final g = v.hintGroups.first;
              expect(g.faded, lessThanOrEqualTo(g.count), reason: where);
            }
          }
        });
      }
    }
  }

  test('generator deterministik untuk seed yang sama', () {
    final t = content.templatesByLevel[5]!.first;
    final a = gen.generate(t, Difficulty.medium, 42);
    final b = gen.generate(t, Difficulty.medium, 42);
    expect(a.instruction, b.instruction);
    expect(a.options.map((o) => o.number), b.options.map((o) => o.number));
  });

  test('numberOptions selalu memuat jawaban dan terurut', () {
    for (var ans = 0; ans <= 10; ans++) {
      final opts = QuestionGenerator.numberOptions(
          // ignore: prefer_const_constructors
          _FixedRandom(), ans, 4, 0, 10);
      expect(opts, contains(ans));
      expect(opts, orderedEquals([...opts]..sort()));
      expect(opts.toSet().length, 4);
    }
  });
}

class _FixedRandom implements Random {
  int _i = 0;
  @override
  int nextInt(int max) => (_i++ * 7) % max;
  @override
  double nextDouble() => 0.5;
  @override
  bool nextBool() => false;
}
