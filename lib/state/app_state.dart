import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/voice.dart';
import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../domain/adaptive.dart';

/// Disediakan lewat override di main(), setelah database dan konten selesai dimuat.
final repositoryProvider = Provider<ProgressRepository>((ref) => throw UnimplementedError());
final contentProvider = Provider<ContentLibrary>((ref) => throw UnimplementedError());
final voiceProvider = Provider<VoiceService>((ref) => throw UnimplementedError());
final initialStateProvider = Provider<AppState>((ref) => throw UnimplementedError());

class AppState {
  final ChildProfile? profile;
  final Set<int> completed;
  final List<RewardRecord> rewards;
  final Map<String, TopicMastery> mastery;
  final AppSettings settings;
  final CertificateRecord? certificate;

  const AppState({
    this.profile,
    this.completed = const {},
    this.rewards = const [],
    this.mastery = const {},
    this.settings = const AppSettings(),
    this.certificate,
  });

  String get avatar => profile?.avatarId ?? 'boy';
  String get nickname => profile?.nickname ?? 'Petualang';
  int get stars => completed.length;

  /// Level N terbuka bila level N-1 selesai. Level 1 selalu terbuka.
  bool isUnlocked(int levelId) => levelId == 1 || completed.contains(levelId - 1);

  /// Level terbuka berikutnya yang belum selesai.
  int get currentLevel {
    for (var i = 1; i <= 10; i++) {
      if (!completed.contains(i)) return i;
    }
    return 10;
  }

  AppState copyWith({
    ChildProfile? profile,
    Set<int>? completed,
    List<RewardRecord>? rewards,
    Map<String, TopicMastery>? mastery,
    AppSettings? settings,
    CertificateRecord? certificate,
    bool clearCertificate = false,
  }) =>
      AppState(
        profile: profile ?? this.profile,
        completed: completed ?? this.completed,
        rewards: rewards ?? this.rewards,
        mastery: mastery ?? this.mastery,
        settings: settings ?? this.settings,
        certificate: clearCertificate ? null : (certificate ?? this.certificate),
      );
}

class AppController extends Notifier<AppState> {
  ProgressRepository get _repo => ref.read(repositoryProvider);

  @override
  AppState build() => ref.read(initialStateProvider);

  static Future<AppState> loadInitial(ProgressRepository repo) async {
    final settings = await repo.loadSettings();
    final profile = await repo.loadProfile();
    if (profile == null) return AppState(settings: settings);
    return AppState(
      profile: profile,
      completed: await repo.loadCompletedLevels(profile.id),
      rewards: await repo.loadRewards(profile.id),
      mastery: await repo.loadMastery(profile.id),
      settings: settings,
      certificate: await repo.loadCertificate(profile.id),
    );
  }

  Future<void> saveProfile(String nickname, String avatar) async {
    final name = nickname.trim().isEmpty ? 'Petualang' : nickname.trim();
    final p = await _repo.saveProfile(name, avatar);
    final settings = state.settings.copyWith(onboardingDone: true);
    await _repo.saveSettings(settings);
    state = state.copyWith(profile: p, settings: settings);
  }

  void updateMastery(TopicMastery m) {
    final p = state.profile;
    if (p == null) return;
    _repo.saveMastery(p.id, m);
    state = state.copyWith(mastery: {...state.mastery, m.topic: m});
  }

  /// Mengembalikan true bila hadiah baru didapat.
  Future<bool> completeLevel(int levelId, int slotsCorrect) async {
    final p = state.profile;
    if (p == null) return false;
    final level = ref.read(contentProvider).level(levelId);
    final isNew = await _repo.completeLevel(
      childId: p.id,
      levelId: levelId,
      slotsCorrect: slotsCorrect,
      stickerId: level.sticker,
      displayedName: p.nickname,
      totalLevels: 10,
    );
    state = state.copyWith(
      completed: await _repo.loadCompletedLevels(p.id),
      rewards: await _repo.loadRewards(p.id),
      certificate: await _repo.loadCertificate(p.id),
    );
    return isNew;
  }

  Future<void> markHalfwayShown() async {
    final s = state.settings.copyWith(halfwayShown: true);
    await _repo.saveSettings(s);
    state = state.copyWith(settings: s);
  }

  Future<void> updateSettings(AppSettings s) async {
    await _repo.saveSettings(s);
    ref.read(voiceProvider).enabled = s.voice;
    state = state.copyWith(settings: s);
  }

  Future<void> updateCertificateName(String name) async {
    final p = state.profile;
    if (p == null || state.certificate == null) return;
    await _repo.updateCertificateName(p.id, name);
    state = state.copyWith(certificate: await _repo.loadCertificate(p.id));
  }

  Future<void> resetProgress() async {
    final p = state.profile;
    if (p == null) return;
    await _repo.resetProgress(p.id);
    state = state.copyWith(
      completed: <int>{},
      rewards: const [],
      mastery: const {},
      settings: state.settings.copyWith(halfwayShown: false),
      clearCertificate: true,
    );
  }
}

final appProvider = NotifierProvider<AppController, AppState>(AppController.new);
