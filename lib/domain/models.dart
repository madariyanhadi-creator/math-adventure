/// Model domain Math Adventure. Dart murni, tanpa dependensi Flutter,
/// supaya semua logika game bisa diuji dengan unit test.
library;

enum Difficulty {
  easy,
  medium,
  advanced;

  Difficulty get up => this == easy ? medium : advanced;
  Difficulty get down => this == advanced ? medium : easy;

  static Difficulty parse(String s) =>
      Difficulty.values.firstWhere((d) => d.name == s, orElse: () => Difficulty.easy);
}

enum InteractionType {
  choice,
  tapSelect,
  dragDrop,
  order,
  match;

  static InteractionType parse(String s) => InteractionType.values
      .firstWhere((t) => t.name == s, orElse: () => InteractionType.choice);
}

/// Hasil satu slot soal, dipakai untuk mastery.
enum Outcome { independent, assisted, unsolved }

enum MasteryStatus { notStarted, learning, practicing, mastered }

enum ShapeKind { circle, triangle, square, rectangle, star }

enum HintKind { countAlong, highlightTarget, showNeighbors, highlightUnit, lineUp }

/// Topik kurikulum. Nilai string disimpan di database dan JSON.
class Topics {
  static const recognition = 'number_recognition';
  static const counting = 'counting';
  static const sequence = 'sequence';
  static const comparison = 'comparison';
  static const addition = 'addition';
  static const subtraction = 'subtraction';
  static const shapes = 'shapes';
  static const patterns = 'patterns';

  static const all = [
    recognition, counting, sequence, comparison, addition, subtraction, shapes, patterns,
  ];

  static const labels = {
    recognition: 'Mengenal angka 1–5',
    counting: 'Membilang 1–10',
    sequence: 'Urutan bilangan',
    comparison: 'Lebih banyak, lebih sedikit',
    addition: 'Penjumlahan sampai 10',
    subtraction: 'Pengurangan sampai 10',
    shapes: 'Bentuk geometri',
    patterns: 'Pola dan urutan ukuran',
  };
}

class ShapeItem {
  final String id;
  final ShapeKind kind;
  final int color; // ARGB
  final double size; // 0.5 – 1.0, relatif terhadap kotak

  const ShapeItem({required this.id, required this.kind, required this.color, this.size = 1.0});
}

class ObjectGroup {
  final String object; // nama aset, misalnya 'apple'
  final int count;
  final int faded; // jumlah benda yang "pergi" (pengurangan)

  const ObjectGroup({required this.object, required this.count, this.faded = 0});
}

sealed class QuestionVisual {
  const QuestionVisual();
}

class NoVisual extends QuestionVisual {
  const NoVisual();
}

class GroupsVisual extends QuestionVisual {
  final List<ObjectGroup> groups;
  final String? operator; // '+', '-' atau null
  final String? equation; // misalnya '2 + 3 = ?'
  final bool scattered;
  /// Benda yang baru ditampilkan saat petunjuk aktif (soal simbol tanpa benda).
  final List<ObjectGroup> hintGroups;
  const GroupsVisual({
    required this.groups,
    this.operator,
    this.equation,
    this.scattered = false,
    this.hintGroups = const [],
  });
}

class SequenceVisual extends QuestionVisual {
  final List<int?> numbers; // null = kotak kosong
  const SequenceVisual(this.numbers);
}

class PatternVisual extends QuestionVisual {
  final List<ShapeItem?> items; // null = kotak kosong
  const PatternVisual(this.items);
}

class AnswerOption {
  final String id;
  final int? number;
  final ObjectGroup? group;
  final ShapeItem? shape;
  const AnswerOption({required this.id, this.number, this.group, this.shape});
}

/// Benda yang bisa diketuk, diseret, atau diurutkan.
class SelectableItem {
  final String id;
  final String? object;
  final ShapeItem? shape;
  final int? number;
  const SelectableItem({required this.id, this.object, this.shape, this.number});
}

sealed class AnswerSpec {
  const AnswerSpec();
}

class OptionAnswer extends AnswerSpec {
  final String optionId;
  const OptionAnswer(this.optionId);
}

class CountAnswer extends AnswerSpec {
  final int count;
  const CountAnswer(this.count);
}

class IdSetAnswer extends AnswerSpec {
  final Set<String> ids;
  const IdSetAnswer(this.ids);
}

class OrderAnswer extends AnswerSpec {
  final List<String> ids;
  const OrderAnswer(this.ids);
}

class PairsAnswer extends AnswerSpec {
  final Map<String, String> pairs; // id kiri -> id kanan
  const PairsAnswer(this.pairs);
}

sealed class AnswerPayload {
  const AnswerPayload();
}

class OptionPayload extends AnswerPayload {
  final String optionId;
  const OptionPayload(this.optionId);
}

class CountPayload extends AnswerPayload {
  final int count;
  const CountPayload(this.count);
}

class IdSetPayload extends AnswerPayload {
  final Set<String> ids;
  const IdSetPayload(this.ids);
}

class OrderPayload extends AnswerPayload {
  final List<String> ids;
  const OrderPayload(this.ids);
}

class PairsPayload extends AnswerPayload {
  final Map<String, String> pairs;
  const PairsPayload(this.pairs);
}

class HintSpec {
  final HintKind kind;
  final String text;
  const HintSpec({required this.kind, required this.text});
}

class Question {
  final String id;
  final String templateId;
  final int levelId;
  final String topic;
  final Difficulty difficulty;
  final InteractionType interaction;
  final String instruction;
  final QuestionVisual visual;
  final List<AnswerOption> options; // choice dan sisi kanan match
  final List<AnswerOption> leftOptions; // sisi kiri match
  final List<SelectableItem> items; // tapSelect, dragDrop, order
  final AnswerSpec answer;
  final HintSpec hint;
  final bool isRemedial;

  const Question({
    required this.id,
    required this.templateId,
    required this.levelId,
    required this.topic,
    required this.difficulty,
    required this.interaction,
    required this.instruction,
    required this.visual,
    required this.answer,
    required this.hint,
    this.options = const [],
    this.leftOptions = const [],
    this.items = const [],
    this.isRemedial = false,
  });

  Question asRemedial() => Question(
        id: id,
        templateId: templateId,
        levelId: levelId,
        topic: topic,
        difficulty: difficulty,
        interaction: interaction,
        instruction: instruction,
        visual: visual,
        answer: answer,
        hint: hint,
        options: options,
        leftOptions: leftOptions,
        items: items,
        isRemedial: true,
      );
}

class QuestionTemplate {
  final String id;
  final int levelId;
  final String topic;
  final String kind;
  final InteractionType interaction;
  final String instruction;
  final String hint;
  final Map<Difficulty, Map<String, dynamic>> params;

  const QuestionTemplate({
    required this.id,
    required this.levelId,
    required this.topic,
    required this.kind,
    required this.interaction,
    required this.instruction,
    required this.hint,
    required this.params,
  });

  bool supports(Difficulty d) => params.containsKey(d);

  factory QuestionTemplate.fromJson(Map<String, dynamic> j, int levelId) {
    final raw = (j['params'] as Map<String, dynamic>);
    return QuestionTemplate(
      id: j['id'] as String,
      levelId: levelId,
      topic: j['topic'] as String,
      kind: j['kind'] as String,
      interaction: InteractionType.parse(j['interaction'] as String),
      instruction: j['instruction'] as String,
      hint: j['hint'] as String,
      params: {
        for (final e in raw.entries)
          Difficulty.parse(e.key): Map<String, dynamic>.from(e.value as Map),
      },
    );
  }
}

class LevelInfo {
  final int id;
  final String world;
  final String topic;
  final String goal;
  final String mission;
  final String region; // nama file di assets/images/regions
  final String sticker;
  final String stickerName;
  final bool mixed; // level 9 dan 10 menarik soal dari level 1–8

  const LevelInfo({
    required this.id,
    required this.world,
    required this.topic,
    required this.goal,
    required this.mission,
    required this.region,
    required this.sticker,
    required this.stickerName,
    this.mixed = false,
  });

  factory LevelInfo.fromJson(Map<String, dynamic> j) => LevelInfo(
        id: j['id'] as int,
        world: j['world'] as String,
        topic: j['topic'] as String,
        goal: j['goal'] as String,
        mission: j['mission'] as String,
        region: j['region'] as String,
        sticker: j['sticker'] as String,
        stickerName: j['stickerName'] as String,
        mixed: (j['mixed'] as bool?) ?? false,
      );
}

/// Nama benda untuk teks instruksi.
const objectNames = {
  'apple': 'apel',
  'orange': 'jeruk',
  'banana': 'pisang',
  'strawberry': 'stroberi',
  'grapes': 'anggur',
  'flower': 'bunga',
  'tree': 'pohon',
  'mushroom': 'jamur',
};

const shapeNames = {
  ShapeKind.circle: 'lingkaran',
  ShapeKind.triangle: 'segitiga',
  ShapeKind.square: 'persegi',
  ShapeKind.rectangle: 'persegi panjang',
  ShapeKind.star: 'bintang',
};

const numberWords = {
  0: 'nol', 1: 'satu', 2: 'dua', 3: 'tiga', 4: 'empat', 5: 'lima',
  6: 'enam', 7: 'tujuh', 8: 'delapan', 9: 'sembilan', 10: 'sepuluh',
};

/// Warna bentuk yang mudah dibedakan anak (beda terang-gelap juga).
class ShapeColors {
  static const red = 0xFFF26B5B;
  static const blue = 0xFF3D8FD1;
  static const yellow = 0xFFFFC93C;
  static const green = 0xFF4FA864;
  static const purple = 0xFF8F6BD6;

  static const all = [red, blue, yellow, green, purple];
  static const names = {
    red: 'merah',
    blue: 'biru',
    yellow: 'kuning',
    green: 'hijau',
    purple: 'ungu',
  };
}
