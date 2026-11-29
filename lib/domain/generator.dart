import 'dart:math';

import 'models.dart';

/// Mengubah template JSON menjadi soal konkret.
/// Deterministik: template + difficulty + seed yang sama selalu menghasilkan soal yang sama.
class QuestionGenerator {
  const QuestionGenerator();

  Question generate(QuestionTemplate t, Difficulty d, int seed) {
    final p = t.params[d] ?? t.params.values.first;
    final r = Random(seed);
    final id = '${t.id}-${d.name}-$seed';
    String instruction(Map<String, String> vars) =>
        _fill((p['instruction'] as String?) ?? t.instruction, vars);
    HintSpec hint(HintKind k, [Map<String, String> vars = const {}]) =>
        HintSpec(kind: k, text: _fill((p['hint'] as String?) ?? t.hint, vars));

    Question q({
      required String text,
      required QuestionVisual visual,
      required AnswerSpec answer,
      required HintSpec h,
      List<AnswerOption> options = const [],
      List<AnswerOption> left = const [],
      List<SelectableItem> items = const [],
    }) =>
        Question(
          id: id,
          templateId: t.id,
          levelId: t.levelId,
          topic: t.topic,
          difficulty: d,
          interaction: t.interaction,
          instruction: text,
          visual: visual,
          answer: answer,
          hint: h,
          options: options,
          leftOptions: left,
          items: items,
        );

    switch (t.kind) {
      case 'count_choice':
        {
          final obj = _pick(r, _objects(p));
          final n = _int(r, p['min'], p['max']);
          final opts = numberOptions(r, n, p['options'] ?? 3, 1, 10);
          final vars = {'n': '$n', 'obj': objectNames[obj] ?? obj};
          return q(
            text: instruction(vars),
            visual: GroupsVisual(
                groups: [ObjectGroup(object: obj, count: n)], scattered: p['scattered'] == true),
            options: _numberOpts(opts),
            answer: OptionAnswer('o${opts.indexOf(n)}'),
            h: hint(HintKind.countAlong, vars),
          );
        }
      case 'numeral_to_group':
        {
          final obj = _pick(r, _objects(p));
          final n = _int(r, p['min'], p['max']);
          final counts = numberOptions(r, n, p['options'] ?? 3, 1, max<int>(5, p['max'] as int));
          counts.shuffle(r);
          final vars = {'n': '$n', 'obj': objectNames[obj] ?? obj};
          return q(
            text: instruction(vars),
            visual: SequenceVisual([n]),
            options: [
              for (var i = 0; i < counts.length; i++)
                AnswerOption(id: 'o$i', group: ObjectGroup(object: obj, count: counts[i])),
            ],
            answer: OptionAnswer('o${counts.indexOf(n)}'),
            h: hint(HintKind.countAlong, vars),
          );
        }
      case 'match_numbers':
        {
          final obj = _pick(r, _objects(p));
          final k = p['pairs'] as int? ?? 3;
          final nums = _distinct(r, k, p['min'] as int, p['max'] as int);
          final right = [...nums]..shuffle(r);
          final left = [...nums]..sort();
          return q(
            text: instruction({'obj': objectNames[obj] ?? obj}),
            visual: const NoVisual(),
            left: [for (var i = 0; i < left.length; i++) AnswerOption(id: 'n$i', number: left[i])],
            options: [
              for (var i = 0; i < right.length; i++)
                AnswerOption(id: 'g$i', group: ObjectGroup(object: obj, count: right[i])),
            ],
            answer: PairsAnswer({
              for (var i = 0; i < left.length; i++) 'n$i': 'g${right.indexOf(left[i])}',
            }),
            h: hint(HintKind.countAlong),
          );
        }
      case 'tap_n':
      case 'drag_n':
        {
          final obj = _pick(r, _objects(p));
          final n = _int(r, p['min'], p['max']);
          final extra = _int(r, p['extraMin'] ?? 1, p['extraMax'] ?? 3);
          final total = min(n + extra, 12);
          final vars = {'n': '$n', 'obj': objectNames[obj] ?? obj};
          return q(
            text: instruction(vars),
            visual: const NoVisual(),
            items: [for (var i = 0; i < total; i++) SelectableItem(id: 'i$i', object: obj)],
            answer: CountAnswer(n),
            h: hint(HintKind.countAlong, vars),
          );
        }
      case 'missing_number':
        {
          final len = p['length'] as int? ?? 4;
          final maxN = p['max'] as int? ?? 10;
          final start = _int(r, p['startMin'] ?? 1, min<int>(p['startMax'] as int? ?? 1, maxN - len + 1));
          final seq = [for (var i = 0; i < len; i++) start + i];
          final hole = _int(r, p['holeMin'] ?? 1, min<int>(p['holeMax'] as int? ?? len - 1, len - 1));
          final answer = seq[hole];
          final opts = numberOptions(r, answer, p['options'] ?? 3, 1, maxN);
          return q(
            text: instruction({}),
            visual: SequenceVisual([for (var i = 0; i < len; i++) i == hole ? null : seq[i]]),
            options: _numberOpts(opts),
            answer: OptionAnswer('o${opts.indexOf(answer)}'),
            h: hint(HintKind.showNeighbors),
          );
        }
      case 'neighbor_number':
        {
          final modes = List<String>.from(p['modes'] ?? ['after']);
          final mode = _pick(r, modes);
          final lo = p['min'] as int? ?? 1;
          final hi = p['max'] as int? ?? 9;
          final n = mode == 'after' ? _int(r, lo, min(hi, 9)) : _int(r, max(lo, 2), hi);
          final answer = mode == 'after' ? n + 1 : n - 1;
          final opts = numberOptions(r, answer, p['options'] ?? 3, 1, 10);
          final word = mode == 'after' ? 'sesudah' : 'sebelum';
          final vars = {'n': '$n', 'mode': word};
          return q(
            text: instruction(vars),
            visual: SequenceVisual(mode == 'after' ? [n, null] : [null, n]),
            options: _numberOpts(opts),
            answer: OptionAnswer('o${opts.indexOf(answer)}'),
            h: hint(HintKind.showNeighbors, vars),
          );
        }
      case 'order_numbers':
        {
          final k = p['count'] as int? ?? 4;
          final nums = _distinct(r, k, p['min'] as int? ?? 1, p['max'] as int? ?? 10);
          final shuffled = [...nums]..shuffle(r);
          final items = [
            for (var i = 0; i < shuffled.length; i++) SelectableItem(id: 'i$i', number: shuffled[i]),
          ];
          final sorted = [...items]..sort((a, b) => a.number!.compareTo(b.number!));
          return q(
            text: instruction({}),
            visual: const NoVisual(),
            items: items,
            answer: OrderAnswer([for (final it in sorted) it.id]),
            h: hint(HintKind.showNeighbors),
          );
        }
      case 'compare_groups':
        {
          final obj = _pick(r, _objects(p));
          final k = p['groups'] as int? ?? 2;
          final minDiff = p['minDiff'] as int? ?? 1;
          final counts = _spaced(r, k, p['min'] as int? ?? 1, p['max'] as int? ?? 10, minDiff);
          counts.shuffle(r);
          final ask = _pick(r, List<String>.from(p['ask'] ?? ['more']));
          final target = ask == 'more'
              ? counts.reduce((a, b) => a > b ? a : b)
              : counts.reduce((a, b) => a < b ? a : b);
          final word = k > 2
              ? (ask == 'more' ? 'paling banyak' : 'paling sedikit')
              : (ask == 'more' ? 'lebih banyak' : 'lebih sedikit');
          return q(
            text: instruction({'ask': word, 'obj': objectNames[obj] ?? obj}),
            visual: const NoVisual(),
            options: [
              for (var i = 0; i < counts.length; i++)
                AnswerOption(id: 'o$i', group: ObjectGroup(object: obj, count: counts[i])),
            ],
            answer: OptionAnswer('o${counts.indexOf(target)}'),
            h: hint(HintKind.lineUp),
          );
        }
      case 'add_choice':
        {
          final obj = _pick(r, _objects(p));
          final sumMax = p['sumMax'] as int? ?? 10;
          final a = _int(r, p['aMin'] ?? 1, p['aMax'] ?? 5);
          final b = _int(r, p['bMin'] ?? 1, min<int>(p['bMax'] as int? ?? 5, sumMax - a));
          final sum = a + b;
          final opts = numberOptions(r, sum, p['options'] ?? 3, 1, 10);
          final symbols = p['symbols'] == true;
          final showObjects = p['showObjects'] != false;
          final vars = {'a': '$a', 'b': '$b', 'obj': objectNames[obj] ?? obj};
          return q(
            text: instruction(vars),
            visual: GroupsVisual(
              groups: showObjects
                  ? [ObjectGroup(object: obj, count: a), ObjectGroup(object: obj, count: b)]
                  : const [],
              operator: '+',
              equation: symbols ? '$a + $b = ?' : null,
              hintGroups: [ObjectGroup(object: obj, count: a), ObjectGroup(object: obj, count: b)],
            ),
            options: _numberOpts(opts),
            answer: OptionAnswer('o${opts.indexOf(sum)}'),
            h: hint(HintKind.countAlong, vars),
          );
        }
      case 'sub_choice':
        {
          final obj = _pick(r, _objects(p));
          final a = _int(r, p['aMin'] ?? 2, p['aMax'] ?? 5);
          final b = _int(r, p['bMin'] ?? 1, min<int>(p['bMax'] as int? ?? a, a));
          final diff = a - b;
          final opts = numberOptions(r, diff, p['options'] ?? 3, 0, 10);
          final symbols = p['symbols'] == true;
          final showObjects = p['showObjects'] != false;
          final vars = {'a': '$a', 'b': '$b', 'obj': objectNames[obj] ?? obj};
          return q(
            text: instruction(vars),
            visual: GroupsVisual(
              groups: showObjects ? [ObjectGroup(object: obj, count: a, faded: b)] : const [],
              operator: '-',
              equation: symbols ? '$a − $b = ?' : null,
              hintGroups: [ObjectGroup(object: obj, count: a, faded: b)],
            ),
            options: _numberOpts(opts),
            answer: OptionAnswer('o${opts.indexOf(diff)}'),
            h: hint(HintKind.countAlong, vars),
          );
        }
      case 'shape_choice':
        {
          final kinds = _kinds(p);
          final k = min<int>(p['options'] as int? ?? 3, kinds.length);
          final chosen = ([...kinds]..shuffle(r)).take(k).toList();
          final target = _pick(r, chosen);
          final colors = [...ShapeColors.all]..shuffle(r);
          return q(
            text: instruction({'shape': shapeNames[target]!}),
            visual: const NoVisual(),
            options: [
              for (var i = 0; i < chosen.length; i++)
                AnswerOption(
                    id: 'o$i',
                    shape: ShapeItem(id: 's$i', kind: chosen[i], color: colors[i % colors.length])),
            ],
            answer: OptionAnswer('o${chosen.indexOf(target)}'),
            h: hint(HintKind.highlightTarget, {'shape': shapeNames[target]!}),
          );
        }
      case 'shape_tap':
        {
          final kinds = _kinds(p);
          final target = _pick(r, kinds);
          final total = p['total'] as int? ?? 6;
          final nTarget = _int(r, p['targetMin'] ?? 2, p['targetMax'] ?? 3);
          final colorMatch = p['colorMatch'] == true;
          final targetColor = _pick(r, ShapeColors.all);
          final others = kinds.where((x) => x != target).toList();
          final items = <SelectableItem>[];
          final answerIds = <String>{};
          for (var i = 0; i < total; i++) {
            final id = 'i$i';
            if (i < nTarget) {
              items.add(SelectableItem(
                  id: id,
                  shape: ShapeItem(
                      id: id,
                      kind: target,
                      color: colorMatch ? targetColor : _pick(r, ShapeColors.all))));
              answerIds.add(id);
            } else if (colorMatch && i < nTarget + 2) {
              // pengecoh: bentuk sama, warna lain
              final other = ShapeColors.all.where((c) => c != targetColor).toList();
              items.add(SelectableItem(
                  id: id, shape: ShapeItem(id: id, kind: target, color: _pick(r, other))));
            } else {
              items.add(SelectableItem(
                  id: id,
                  shape: ShapeItem(id: id, kind: _pick(r, others), color: _pick(r, ShapeColors.all))));
            }
          }
          items.shuffle(r);
          final vars = {
            'shape': shapeNames[target]!,
            'color': colorMatch ? ' ${ShapeColors.names[targetColor]}' : '',
          };
          return q(
            text: instruction(vars),
            visual: const NoVisual(),
            items: items,
            answer: IdSetAnswer(answerIds),
            h: hint(HintKind.highlightTarget, vars),
          );
        }
      case 'pattern_next':
        {
          final unitLen = p['unit'] as int? ?? 2;
          final repeats = p['repeats'] as int? ?? 2;
          final mode = p['mode'] as String? ?? 'both';
          final kinds = ([...ShapeKind.values]..shuffle(r)).take(unitLen).toList();
          final colors = ([...ShapeColors.all]..shuffle(r)).take(unitLen).toList();
          ShapeItem unitItem(int i, String id) => ShapeItem(
                id: id,
                kind: mode == 'color' ? kinds.first : kinds[i],
                color: mode == 'shape' ? colors.first : colors[i],
              );
          final seqLen = unitLen * repeats + 1;
          final seq = [for (var i = 0; i < seqLen; i++) unitItem(i % unitLen, 'p$i')];
          final answerItem = seq.last;
          final optCount = min<int>(p['options'] as int? ?? 3, unitLen + 1);
          final optItems = <ShapeItem>[answerItem];
          for (var i = 0; i < unitLen && optItems.length < optCount; i++) {
            final cand = unitItem(i, 'c$i');
            if (!_sameShape(cand, answerItem)) optItems.add(cand);
          }
          var guard = 0;
          while (optItems.length < optCount && guard++ < 50) {
            final cand = ShapeItem(id: 'x$guard', kind: _pick(r, ShapeKind.values), color: _pick(r, ShapeColors.all));
            if (!optItems.any((o) => _sameShape(o, cand))) optItems.add(cand);
          }
          optItems.shuffle(r);
          return q(
            text: instruction({}),
            visual: PatternVisual([...seq.take(seqLen - 1), null]),
            options: [for (var i = 0; i < optItems.length; i++) AnswerOption(id: 'o$i', shape: optItems[i])],
            answer: OptionAnswer('o${optItems.indexWhere((o) => _sameShape(o, answerItem))}'),
            h: hint(HintKind.highlightUnit),
          );
        }
      case 'size_order':
        {
          final k = p['count'] as int? ?? 3;
          final kind = _pick(r, _kinds(p));
          final color = _pick(r, ShapeColors.all);
          final sizes = [for (var i = 0; i < k; i++) 0.45 + 0.55 * i / max(1, k - 1)];
          final items = [
            for (var i = 0; i < k; i++)
              SelectableItem(id: 'i$i', shape: ShapeItem(id: 'i$i', kind: kind, color: color, size: sizes[i])),
          ];
          final answer = [for (final it in items) it.id]; // kecil ke besar
          items.shuffle(r);
          return q(
            text: instruction({'shape': shapeNames[kind]!}),
            visual: const NoVisual(),
            items: items,
            answer: OrderAnswer(answer),
            h: hint(HintKind.lineUp),
          );
        }
    }
    throw ArgumentError('Jenis template tidak dikenal: ${t.kind}');
  }

  // ---------- helper ----------

  static String _fill(String s, Map<String, String> vars) {
    var out = s;
    vars.forEach((k, v) => out = out.replaceAll('{$k}', v));
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static int _int(Random r, dynamic lo, dynamic hi) {
    final a = (lo as num).toInt();
    final b = (hi as num).toInt();
    if (b <= a) return a;
    return a + r.nextInt(b - a + 1);
  }

  static T _pick<T>(Random r, List<T> xs) => xs[r.nextInt(xs.length)];

  static List<String> _objects(Map<String, dynamic> p) =>
      List<String>.from(p['objects'] ?? const ['apple', 'orange', 'strawberry']);

  static List<ShapeKind> _kinds(Map<String, dynamic> p) {
    final names = List<String>.from(p['kinds'] ?? const ['circle', 'triangle', 'square']);
    return [for (final n in names) ShapeKind.values.firstWhere((k) => k.name == n)];
  }

  static bool _sameShape(ShapeItem a, ShapeItem b) => a.kind == b.kind && a.color == b.color;

  static List<AnswerOption> _numberOpts(List<int> nums) =>
      [for (var i = 0; i < nums.length; i++) AnswerOption(id: 'o$i', number: nums[i])];

  static List<int> _distinct(Random r, int k, int lo, int hi) {
    final pool = [for (var i = lo; i <= hi; i++) i]..shuffle(r);
    return pool.take(min(k, pool.length)).toList();
  }

  /// k angka berbeda dengan selisih minimal [minDiff] antara terbesar/terkecil dan tetangganya.
  static List<int> _spaced(Random r, int k, int lo, int hi, int minDiff) {
    for (var attempt = 0; attempt < 200; attempt++) {
      final xs = _distinct(r, k, lo, hi)..sort();
      var ok = true;
      for (var i = 1; i < xs.length; i++) {
        if (xs[i] - xs[i - 1] < minDiff) ok = false;
      }
      if (ok) return xs;
    }
    return [for (var i = 0; i < k; i++) min(hi, lo + i * minDiff)];
  }

  /// Pilihan angka: selalu memuat jawaban, tanpa duplikat, terurut naik.
  static List<int> numberOptions(Random r, int answer, int k, int lo, int hi) {
    final near = <int>[
      for (var d = 1; d <= 3; d++) ...[answer - d, answer + d],
    ].where((x) => x >= lo && x <= hi).toList()
      ..shuffle(r);
    final out = <int>{answer};
    for (final x in near) {
      if (out.length >= k) break;
      out.add(x);
    }
    var x = lo;
    while (out.length < k && x <= hi) {
      out.add(x);
      x++;
    }
    return out.toList()..sort();
  }
}
