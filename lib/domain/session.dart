import 'dart:math';

import 'adaptive.dart';
import 'evaluator.dart';
import 'generator.dart';
import 'models.dart';

/// Apa yang terjadi setelah anak menjawab.
enum AnswerFeedback {
  correct, // benar
  retry, // keliru pertama: coba lagi tanpa hint
  retryWithHint, // keliru kedua: hint visual muncul otomatis
  demo, // keliru ketiga: tunjukkan jawaban dengan lembut, slot ditutup
}

class SubmitResult {
  final AnswerFeedback feedback;
  final Outcome? outcome; // terisi saat slot ditutup
  final AdaptiveDecision? decision;
  const SubmitResult(this.feedback, {this.outcome, this.decision});
}

/// Satu catatan jawaban untuk disimpan ke answer_history.
class AnswerLog {
  final String questionId;
  final String templateId;
  final String topic;
  final Difficulty difficulty;
  final bool isCorrect;
  final int attempt;
  final bool hintUsed;
  final bool isRemedial;
  const AnswerLog({
    required this.questionId,
    required this.templateId,
    required this.topic,
    required this.difficulty,
    required this.isCorrect,
    required this.attempt,
    required this.hintUsed,
    required this.isRemedial,
  });
}

class SessionConfig {
  static const slots = 5;
  static const completionTarget = 4;
  static const maxRemedial = 3;
  static const maxAttempts = 3;
}

/// Mengatur satu sesi level: 5 slot soal, percobaan, hint, soal remedial, dan mastery.
/// Murni logika: penyimpanan dilakukan oleh pemanggil lewat [onAnswer] dan [onMastery].
class LevelSession {
  final LevelInfo level;
  final Map<int, List<QuestionTemplate>> templatesByLevel;
  final Map<String, TopicMastery> mastery;
  final String sessionId;
  final Random _rng;
  final QuestionGenerator _gen;
  final AnswerEvaluator _eval;
  final AdaptiveEngine _engine;
  final void Function(AnswerLog log)? onAnswer;
  final void Function(TopicMastery m)? onMastery;

  int slotIndex = 0; // slot yang sudah ditutup
  int slotsCorrect = 0;
  int remedialCount = 0;
  int wrongCount = 0;
  bool hintUsed = false;
  bool _pendingRemedial = false;
  String? _remedialTopic;
  final List<String> _recentTemplates = [];
  late Question current;

  LevelSession({
    required this.level,
    required this.templatesByLevel,
    required Map<String, TopicMastery> initialMastery,
    required this.sessionId,
    int seed = 0,
    this.onAnswer,
    this.onMastery,
    QuestionGenerator generator = const QuestionGenerator(),
    AnswerEvaluator evaluator = const AnswerEvaluator(),
    AdaptiveEngine engine = const AdaptiveEngine(),
  })  : mastery = Map.of(initialMastery),
        _rng = Random(seed),
        _gen = generator,
        _eval = evaluator,
        _engine = engine {
    current = _nextQuestion();
  }

  bool get isFinished => slotIndex >= SessionConfig.slots;
  bool get isCompleted => slotsCorrect >= SessionConfig.completionTarget;

  /// Nomor soal yang sedang tampil, 1-based, untuk progress bar.
  int get displaySlot => min(slotIndex + 1, SessionConfig.slots);

  TopicMastery masteryOf(String topic) => mastery[topic] ?? TopicMastery(topic: topic);

  void requestHint() => hintUsed = true;

  SubmitResult submit(AnswerPayload payload) {
    final correct = _eval.isCorrect(current, payload);
    final attempt = wrongCount + 1;
    onAnswer?.call(AnswerLog(
      questionId: current.id,
      templateId: current.templateId,
      topic: current.topic,
      difficulty: current.difficulty,
      isCorrect: correct,
      attempt: attempt,
      hintUsed: hintUsed,
      isRemedial: current.isRemedial,
    ));

    if (correct) {
      final outcome = (wrongCount == 0 && !hintUsed) ? Outcome.independent : Outcome.assisted;
      final decision = _closeSlot(outcome);
      return SubmitResult(AnswerFeedback.correct, outcome: outcome, decision: decision);
    }
    wrongCount++;
    if (wrongCount == 1) return const SubmitResult(AnswerFeedback.retry);
    if (wrongCount == 2) {
      hintUsed = true;
      return const SubmitResult(AnswerFeedback.retryWithHint);
    }
    final decision = _closeSlot(Outcome.unsolved);
    return SubmitResult(AnswerFeedback.demo, outcome: Outcome.unsolved, decision: decision);
  }

  /// Dipanggil setelah layar umpan balik ditutup. Mengembalikan soal berikutnya, atau null jika sesi selesai.
  Question? advance() {
    if (isFinished) return null;
    current = _nextQuestion();
    return current;
  }

  AdaptiveDecision _closeSlot(Outcome outcome) {
    final topic = current.topic;
    final decision = _engine.record(
      masteryOf(topic),
      AttemptRecord(outcome, current.difficulty, sessionId),
    );
    mastery[topic] = decision.mastery;
    onMastery?.call(decision.mastery);

    if (!current.isRemedial) {
      slotIndex++;
      if (outcome != Outcome.unsolved) slotsCorrect++;
    }
    if (decision.remedialNext && remedialCount < SessionConfig.maxRemedial) {
      _pendingRemedial = true;
      _remedialTopic = topic;
    }
    wrongCount = 0;
    hintUsed = false;
    return decision;
  }

  Question _nextQuestion() {
    if (_pendingRemedial) {
      _pendingRemedial = false;
      remedialCount++;
      final topic = _remedialTopic!;
      final d = masteryOf(topic).difficulty.down;
      final t = _pickTemplate(topic, d);
      return _gen.generate(t, _supported(t, d), _rng.nextInt(1 << 30)).asRemedial();
    }
    final topic = level.mixed ? _pickMixedTopic() : level.topic;
    final d = masteryOf(topic).difficulty;
    final t = _pickTemplate(topic, d);
    return _gen.generate(t, _supported(t, d), _rng.nextInt(1 << 30));
  }

  Difficulty _supported(QuestionTemplate t, Difficulty d) {
    if (t.supports(d)) return d;
    for (final alt in [d.down, d.up, Difficulty.easy, Difficulty.medium, Difficulty.advanced]) {
      if (t.supports(alt)) return alt;
    }
    return d;
  }

  List<QuestionTemplate> _templatesFor(String topic) {
    if (!level.mixed) {
      final own = templatesByLevel[level.id] ?? const [];
      final matching = own.where((t) => t.topic == topic).toList();
      if (matching.isNotEmpty) return matching;
    }
    return [
      for (final list in templatesByLevel.values)
        for (final t in list)
          if (t.topic == topic) t,
    ];
  }

  QuestionTemplate _pickTemplate(String topic, Difficulty d) {
    final all = _templatesFor(topic);
    if (all.isEmpty) throw StateError('Tidak ada template untuk topik $topic');
    var pool = all.where((t) => t.supports(d)).toList();
    if (pool.isEmpty) pool = all;
    // Hindari template yang baru dipakai supaya variasi terasa (aturan PRD 5).
    final fresh = pool.where((t) => !_recentTemplates.contains(t.id)).toList();
    final chosen = (fresh.isNotEmpty ? fresh : pool)[_rng.nextInt((fresh.isNotEmpty ? fresh : pool).length)];
    _recentTemplates.add(chosen.id);
    if (_recentTemplates.length > 2) _recentTemplates.removeAt(0);
    return chosen;
  }

  /// Level 9 dan 10: topik dengan mastery paling rendah lebih sering muncul.
  String _pickMixedTopic() {
    final weights = <String, double>{};
    for (final topic in Topics.all) {
      final m = masteryOf(topic);
      final base = switch (m.status) {
        MasteryStatus.notStarted => 3.0,
        MasteryStatus.learning => 3.0,
        MasteryStatus.practicing => 2.0,
        MasteryStatus.mastered => 1.0,
      };
      weights[topic] = base;
    }
    final total = weights.values.fold<double>(0, (a, b) => a + b);
    var x = _rng.nextDouble() * total;
    for (final e in weights.entries) {
      x -= e.value;
      if (x <= 0) return e.key;
    }
    return Topics.all.last;
  }
}
