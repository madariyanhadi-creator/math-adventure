import 'models.dart';

/// Menilai jawaban anak terhadap kunci jawaban soal.
class AnswerEvaluator {
  const AnswerEvaluator();

  bool isCorrect(Question q, AnswerPayload payload) {
    final a = q.answer;
    return switch (a) {
      OptionAnswer() => payload is OptionPayload && payload.optionId == a.optionId,
      CountAnswer() => switch (payload) {
          CountPayload(:final count) => count == a.count,
          IdSetPayload(:final ids) => ids.length == a.count,
          _ => false,
        },
      IdSetAnswer() => payload is IdSetPayload &&
          payload.ids.length == a.ids.length &&
          payload.ids.containsAll(a.ids),
      OrderAnswer() => payload is OrderPayload && _listEquals(payload.ids, _orderValues(q, a)),
      PairsAnswer() => payload is PairsPayload && _pairsCorrect(q, payload.pairs, a.pairs),
    };
  }

  /// Urutan benar dibandingkan lewat nilai, jadi dua kartu bernilai sama tetap dianggap benar.
  List<String> _orderValues(Question q, OrderAnswer a) => a.ids;

  bool _pairsCorrect(Question q, Map<String, String> given, Map<String, String> expected) {
    if (given.length != expected.length) return false;
    // Bandingkan jumlah benda, bukan id, supaya kelompok dengan jumlah sama tetap benar.
    int? countOf(String id) => q.options.where((o) => o.id == id).firstOrNull?.group?.count;
    int? numberOf(String id) => q.leftOptions.where((o) => o.id == id).firstOrNull?.number;
    for (final e in given.entries) {
      if (numberOf(e.key) == null || numberOf(e.key) != countOf(e.value)) return false;
    }
    return true;
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
