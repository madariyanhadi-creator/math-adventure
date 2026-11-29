import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class LevelIntroScreen extends ConsumerStatefulWidget {
  final int levelId;
  const LevelIntroScreen({super.key, required this.levelId});
  @override
  ConsumerState<LevelIntroScreen> createState() => _LevelIntroScreenState();
}

class _LevelIntroScreenState extends ConsumerState<LevelIntroScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lv = ref.read(contentProvider).level(widget.levelId);
      ref.read(voiceProvider).speak('${lv.world}. ${lv.mission}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider);
    final lv = ref.watch(contentProvider).level(widget.levelId);
    if (!s.isUnlocked(lv.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/map'));
    }
    return Scaffold(
      body: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 520,
          child: Image.asset(Assets.region(lv.region), fit: BoxFit.cover),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 380,
          height: 160,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00FFF7E8), AppColors.cream],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 520,
          bottom: 0,
          child: Container(color: AppColors.cream),
        ),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(children: [
                SquareIconButton(
                    icon: Icons.arrow_back_rounded, label: 'Kembali ke peta', onPressed: () => context.go('/map')),
                const SizedBox(width: 14),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 6, 22, 6),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.coral,
                        child: Text('${lv.id}', style: AppText.number(26)),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                          child: Text(lv.world,
                              style: AppText.title(26), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ]),
                  ),
                ),
              ]),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Image.asset(Assets.expression(s.avatar, Expr.surprised), width: 140),
                const SizedBox(width: 12),
                Expanded(child: SpeechBubble(text: lv.mission, fontSize: 21)),
              ]),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(children: [
                  Image.asset(Assets.sticker(lv.sticker), width: 64, height: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text('Tujuan: ${lv.goal}\nHadiah: 1 bintang, 1 stamp, stiker ${lv.stickerName.toLowerCase()}',
                        style: AppText.bodyText(16, color: AppColors.navySoft)),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: SizedBox(
                width: double.infinity,
                child: BigButton(
                  label: 'Mulai Misi',
                  icon: Icons.play_arrow_rounded,
                  height: 80,
                  fontSize: 30,
                  onPressed: () => context.go('/play/${lv.id}'),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
