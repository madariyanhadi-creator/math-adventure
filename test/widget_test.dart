import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_adventure/core/widgets.dart';
import 'package:math_adventure/domain/generator.dart';
import 'package:math_adventure/domain/models.dart';
import 'package:math_adventure/features/gameplay/interactions.dart';

import 'helpers.dart';

/// File ini sengaja ada supaya `flutter create .` tidak membuat tes contoh yang merujuk ke MyApp.
void main() {
  testWidgets('BigButton memanggil onPressed saat diketuk', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: BigButton(label: 'Mulai', onPressed: () => taps++))),
    ));
    await tester.tap(find.text('Mulai'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('Pilihan ganda mengirim jawaban yang diketuk', (tester) async {
    final content = loadContent();
    final t = content.templatesByLevel[3]!.firstWhere((t) => t.kind == 'missing_number');
    final q = const QuestionGenerator().generate(t, Difficulty.easy, 7);
    AnswerPayload? sent;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: buildInteraction(InteractionProps(
            q: q,
            hint: false,
            reveal: false,
            locked: false,
            onSubmit: (p) => sent = p,
          )),
        ),
      ),
    ));
    final first = q.options.first;
    await tester.tap(find.text('${first.number}'));
    await tester.pump();
    expect(sent, isA<OptionPayload>());
    expect((sent as OptionPayload).optionId, first.id);
  });
}
