import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final content = ref.watch(contentProvider);
    final next = content.level(s.currentLevel);
    final allDone = s.completed.length >= 10;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.skyBlue, Color(0xFFE3F5FB), AppColors.cream],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(children: [
                FaceBadge(asset: Assets.face(s.avatar), size: 68),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Halo, Petualang!', style: AppText.title(28)),
                    Text(s.nickname, style: AppText.bodyText(15, color: AppColors.navySoft)),
                  ]),
                ),
                StarCounter(stars: s.stars),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Bintang ajaib terkumpul', style: AppText.bodyText(15, weight: FontWeight.w800)),
                    Text('${s.stars} dari 10', style: AppText.bodyText(15, weight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 8),
                  ProgressPill(value: s.stars / 10, color: AppColors.sunshine),
                ]),
              ),
            ),
            Expanded(
              child: Stack(children: [
                Positioned(
                  right: 24,
                  top: 70,
                  width: 230,
                  height: 200,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(40),
                    child: Image.asset(Assets.region(next.region), fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  left: 24,
                  top: 16,
                  width: 280,
                  child: SpeechBubble(
                    text: allDone ? 'Kamu Juara Mathland! Main lagi, yuk!' : 'Hari ini kita ke ${next.world}, yuk!',
                  ),
                ),
                Positioned(
                  left: 40,
                  bottom: 0,
                  top: 120,
                  child: Image.asset(Assets.poseMain(s.avatar), fit: BoxFit.contain),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: SizedBox(
                width: double.infinity,
                child: BigButton(
                  label: 'Mulai Petualangan',
                  icon: Icons.play_arrow_rounded,
                  height: 80,
                  fontSize: 30,
                  onPressed: () => context.go('/map'),
                ),
              ),
            ),
            _BottomNav(),
          ]),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, String route, {bool active = false, bool quiet = false}) => Expanded(
          child: Semantics(
            button: true,
            label: label,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => context.go(route),
              child: Container(
                height: 76,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFE3F3FB) : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, size: quiet ? 26 : 30, color: quiet ? AppColors.navySoft : AppColors.navy),
                  const SizedBox(height: 2),
                  Text(label,
                      style: AppText.bodyText(13,
                          weight: FontWeight.w800, color: quiet ? AppColors.navySoft : AppColors.navy)),
                ]),
              ),
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [BoxShadow(color: Color(0x1F34445D), blurRadius: 18, offset: Offset(0, -2))],
      ),
      child: Row(children: [
        item(Icons.home_rounded, 'Beranda', '/home', active: true),
        item(Icons.menu_book_rounded, 'Buku Stiker', '/stickers'),
        item(Icons.emoji_events_rounded, 'Pencapaian', '/achievements'),
        item(Icons.lock_rounded, 'Orang Tua', '/parent', quiet: true),
      ]),
    );
  }
}
