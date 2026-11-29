import 'package:go_router/go_router.dart';

import '../features/achievements_screen.dart';
import '../features/certificate_screen.dart';
import '../features/character_select_screen.dart';
import '../features/gameplay/gameplay_screen.dart';
import '../features/home_screen.dart';
import '../features/level_complete_screen.dart';
import '../features/level_intro_screen.dart';
import '../features/map_screen.dart';
import '../features/onboarding_screen.dart';
import '../features/parent_corner_screen.dart';
import '../features/settings_screen.dart';
import '../features/splash_screen.dart';
import '../features/sticker_book_screen.dart';

int _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? 1;

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (c, s) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (c, s) => const OnboardingScreen()),
    GoRoute(path: '/character', builder: (c, s) => const CharacterSelectScreen()),
    GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
    GoRoute(path: '/map', builder: (c, s) => const MapScreen()),
    GoRoute(path: '/level/:id', builder: (c, s) => LevelIntroScreen(levelId: _id(s))),
    GoRoute(path: '/play/:id', builder: (c, s) => GameplayScreen(levelId: _id(s))),
    GoRoute(
      path: '/complete/:id',
      builder: (c, s) {
        final extra = s.extra is LevelResult ? s.extra as LevelResult : const LevelResult(completed: true, isNewReward: false, slotsCorrect: 5);
        return LevelCompleteScreen(levelId: _id(s), result: extra);
      },
    ),
    GoRoute(path: '/stickers', builder: (c, s) => const StickerBookScreen()),
    GoRoute(path: '/achievements', builder: (c, s) => const AchievementsScreen()),
    GoRoute(path: '/certificate', builder: (c, s) => const CertificateScreen()),
    // Parent Corner punya gerbang sendiri di dalam layarnya.
    GoRoute(path: '/parent', builder: (c, s) => const ParentCornerScreen()),
    GoRoute(path: '/parent/settings', builder: (c, s) => const SettingsScreen()),
  ],
);
