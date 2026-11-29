import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/voice.dart';
import 'data/content_repository.dart';
import 'data/database.dart';
import 'data/progress_repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait saja, layar penuh, sesuai Visual Design Blueprint.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final db = await AppDatabase.open();
  final repo = ProgressRepository(db);
  final content = await ContentLibrary.load(rootBundle);
  final initial = await AppController.loadInitial(repo);
  final voice = VoiceService()..enabled = initial.settings.voice;
  await voice.init();

  runApp(ProviderScope(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
      contentProvider.overrideWithValue(content),
      voiceProvider.overrideWithValue(voice),
      initialStateProvider.overrideWithValue(initial),
    ],
    child: const MathAdventureApp(),
  ));
}

class MathAdventureApp extends StatelessWidget {
  const MathAdventureApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Math Adventure',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: appRouter,
      );
}
