import 'dart:convert';

import 'models.dart';

/// Ambang yang bisa disetel ulang setelah uji pakai, tanpa mengubah logika.
class AdaptiveConfig {
  static const windowSize = 5;
  static const upAfterIndependent = 2;
  static const downAfterStruggles = 2;
  static const practicingCorrect = 3;
  static const masteredIndependent = 4;
  static const masteredMinHigherDifficulty = 2;
  static const masteredMinSessions = 2;
  static const demoteBelowIndependent = 3;
}

class AttemptRecord {
  final Outcome outcome;
  final Difficulty difficulty;
  final String sessionId;
  const AttemptRecord(this.outcome, this.difficulty, this.sessionId);

  Map<String, dynamic> toJson() => {'o': outcome.name, 'd': difficulty.name, 's': sessionId};
  factory AttemptRecord.fromJson(Map<String, dynamic> j) => AttemptRecord(
        Outcome.values.firstWhere((o) => o.name == j['o']),
        Difficulty.parse(j['d'] as String),
        j['s'] as String,
      );
}

class TopicMastery {
  final String topic;
  final Difficulty difficulty;
  final MasteryStatus status;
  final List<AttemptRecord> window;

  const TopicMastery({
    required this.topic,
    this.difficulty = Difficulty.easy,
    this.status = MasteryStatus.notStarted,
    this.window = const [],
  });

  int get independentCount => window.where((w) => w.outcome == Outcome.independent).length;

  String windowJson() => jsonEncode([for (final w in window) w.toJson()]);
  static List<AttemptRecord> parseWindow(String s) => [
        for (final e in jsonDecode(s) as List) AttemptRecord.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
}

/// Alasan keputusan disimpan supaya perilaku engine bisa dijelaskan.
enum DecisionReason {
  none,
  twoIndependentCorrect,
  twoStruggles,
  unsolvedRemedial,
}

class AdaptiveDecision {
  final TopicMastery mastery;
  final DecisionReason reason;
  final bool remedialNext;
  const AdaptiveDecision(this.mastery, this.reason, {this.remedialNext = false});
}

/// Engine adaptif berbasis aturan (PRD bagian 7). Tidak memakai machine learning.
class AdaptiveEngine {
  const AdaptiveEngine();

  AdaptiveDecision record(TopicMastery m, AttemptRecord r) {
    final window = [...m.window, r];
    while (window.length > AdaptiveConfig.windowSize) {
      window.removeAt(0);
    }
    var difficulty = m.difficulty;
    var reason = DecisionReason.none;

    // Hanya hitung jawaban di tingkat kesulitan saat ini, supaya naik/turun selalu satu langkah.
    final atCurrent = window.where((w) => w.difficulty == difficulty).toList();
    final tail = atCurrent.reversed.toList();

    if (_streak(tail, (o) => o == Outcome.independent) >= AdaptiveConfig.upAfterIndependent &&
        difficulty != Difficulty.advanced) {
      difficulty = difficulty.up;
      reason = DecisionReason.twoIndependentCorrect;
    } else if (_streak(tail, (o) => o != Outcome.independent) >= AdaptiveConfig.downAfterStruggles &&
        difficulty != Difficulty.easy) {
      difficulty = difficulty.down;
      reason = DecisionReason.twoStruggles;
    }

    final remedial = r.outcome == Outcome.unsolved;
    if (remedial && reason == DecisionReason.none) reason = DecisionReason.unsolvedRemedial;

    final updated = TopicMastery(
      topic: m.topic,
      difficulty: difficulty,
      window: window,
      status: statusFor(window, m.status),
    );
    return AdaptiveDecision(updated, reason, remedialNext: remedial);
  }

  /// Status mastery dihitung ulang dari rolling window.
  MasteryStatus statusFor(List<AttemptRecord> window, MasteryStatus previous) {
    if (window.isEmpty) return MasteryStatus.notStarted;
    final independent = window.where((w) => w.outcome == Outcome.independent).toList();
    final correct = window.where((w) => w.outcome != Outcome.unsolved).length;
    final higher = independent.where((w) => w.difficulty != Difficulty.easy).length;
    final sessions = independent.map((w) => w.sessionId).toSet().length;

    final mastered = window.length >= AdaptiveConfig.windowSize &&
        independent.length >= AdaptiveConfig.masteredIndependent &&
        higher >= AdaptiveConfig.masteredMinHigherDifficulty &&
        sessions >= AdaptiveConfig.masteredMinSessions;
    if (mastered) return MasteryStatus.mastered;
    if (previous == MasteryStatus.mastered &&
        independent.length >= AdaptiveConfig.demoteBelowIndependent) {
      return MasteryStatus.mastered;
    }
    if (correct >= AdaptiveConfig.practicingCorrect) return MasteryStatus.practicing;
    return MasteryStatus.learning;
  }

  static int _streak(List<AttemptRecord> newestFirst, bool Function(Outcome) test) {
    var n = 0;
    for (final w in newestFirst) {
      if (!test(w.outcome)) break;
      n++;
    }
    return n;
  }
}
