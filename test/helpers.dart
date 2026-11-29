import 'dart:io';

import 'package:math_adventure/data/content_repository.dart';
import 'package:math_adventure/domain/models.dart';

ContentLibrary loadContent() {
  final dir = 'assets/content';
  return ContentLibrary.fromJsonStrings(
    File('$dir/levels.json').readAsStringSync(),
    {for (var i = 1; i <= 10; i++) i: File('$dir/level_${i.toString().padLeft(2, '0')}.json').readAsStringSync()},
  );
}

/// Jawaban benar untuk soal apa pun, seperti yang akan diberikan anak.
AnswerPayload correctPayload(Question q) => switch (q.answer) {
      OptionAnswer(:final optionId) => OptionPayload(optionId),
      CountAnswer(:final count) => q.interaction == InteractionType.tapSelect
          ? IdSetPayload({for (final it in q.items.take(count)) it.id})
          : CountPayload(count),
      IdSetAnswer(:final ids) => IdSetPayload(ids),
      OrderAnswer(:final ids) => OrderPayload(ids),
      PairsAnswer(:final pairs) => PairsPayload(pairs),
    };

/// Jawaban yang pasti keliru.
AnswerPayload wrongPayload(Question q) => switch (q.answer) {
      OptionAnswer(:final optionId) => OptionPayload(q.options.firstWhere((o) => o.id != optionId).id),
      CountAnswer(:final count) => CountPayload(count + 1),
      IdSetAnswer() => const IdSetPayload({}),
      OrderAnswer(:final ids) => OrderPayload(ids.reversed.toList()),
      PairsAnswer(:final pairs) => PairsPayload({
          for (var i = 0; i < pairs.length; i++)
            pairs.keys.elementAt(i): pairs.values.elementAt((i + 1) % pairs.length),
        }),
    };
