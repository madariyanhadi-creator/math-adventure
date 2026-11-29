import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import '../domain/models.dart';

/// Konten soal dibaca dari asset JSON, bukan dari database.
class ContentLibrary {
  final List<LevelInfo> levels;
  final Map<int, List<QuestionTemplate>> templatesByLevel;
  const ContentLibrary(this.levels, this.templatesByLevel);

  LevelInfo level(int id) => levels.firstWhere((l) => l.id == id);

  static ContentLibrary fromJsonStrings(String levelsJson, Map<int, String> levelFiles) {
    final levels = [
      for (final e in jsonDecode(levelsJson) as List) LevelInfo.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    final templates = <int, List<QuestionTemplate>>{};
    levelFiles.forEach((id, s) {
      final j = jsonDecode(s) as Map<String, dynamic>;
      templates[id] = [
        for (final t in j['templates'] as List)
          QuestionTemplate.fromJson(Map<String, dynamic>.from(t as Map), id),
      ];
    });
    return ContentLibrary(levels, templates);
  }

  static Future<ContentLibrary> load(AssetBundle bundle) async {
    final levelsJson = await bundle.loadString('assets/content/levels.json');
    final files = <int, String>{};
    for (var i = 1; i <= 10; i++) {
      files[i] = await bundle.loadString('assets/content/level_${i.toString().padLeft(2, '0')}.json');
    }
    return fromJsonStrings(levelsJson, files);
  }
}
