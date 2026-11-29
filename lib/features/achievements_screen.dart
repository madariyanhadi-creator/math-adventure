import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final n = s.completed.length;
    final badges = [
      (Assets.medal, 'Petualangan Pertama', 'Selesaikan dunia pertama', n >= 1),
      (Assets.crown, 'Pengumpul Bintang', 'Kumpulkan 3 bintang', n >= 3),
      (Assets.chest, 'Penjelajah 5 Dunia', 'Selesaikan 5 dunia', n >= 5),
      (Assets.trophy, 'Juara Mathland', 'Selesaikan 10 dunia', n >= 10),
    ];
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE9E2FA), AppColors.cream],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            ScreenHeader(title: 'Pencapaian', onBack: () => context.go('/home')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
                SoftCard(
                  child: Column(children: [
                    Row(children: [
                      Image.asset(Assets.star, width: 72),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('$n dari 10 Bintang Ajaib', style: AppText.title(26)),
                          Text(n < 5 ? 'Perayaan setengah jalan di bintang ke-5' : 'Menuju Juara Mathland!',
                              style: AppText.bodyText(15, color: AppColors.navySoft)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    ProgressPill(value: n / 10, color: AppColors.sunshine, height: 22),
                  ]),
                ),
                const SizedBox(height: 20),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 18,
                  childAspectRatio: 0.95,
                  children: [
                    for (final b in badges) _Badge(image: b.$1, title: b.$2, sub: b.$3, earned: b.$4),
                  ],
                ),
                const SizedBox(height: 24),
                BigButton.secondary(
                  label: n >= 10 ? 'Lihat Sertifikat' : 'Sertifikat (terbuka di 10 dunia)',
                  onPressed: n >= 10 ? () => context.go('/certificate') : null,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String image;
  final String title;
  final String sub;
  final bool earned;
  const _Badge({required this.image, required this.title, required this.sub, required this.earned});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: earned ? Colors.white : const Color(0xFFF7F5FB),
          borderRadius: BorderRadius.circular(32),
          border: earned ? null : Border.all(color: const Color(0xFFD9D1EE), width: 3),
          boxShadow: earned ? const [BoxShadow(color: Color(0xFFE3DAF7), offset: Offset(0, 5))] : null,
        ),
        child: Column(children: [
          Expanded(
            child: Opacity(
              opacity: earned ? 1 : 0.35,
              child: ColorFiltered(
                colorFilter: earned
                    ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                    : const ColorFilter.matrix(<double>[
                        0.33, 0.33, 0.33, 0, 0, //
                        0.33, 0.33, 0.33, 0, 0, //
                        0.33, 0.33, 0.33, 0, 0, //
                        0, 0, 0, 1, 0,
                      ]),
                child: Image.asset(image, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center, style: AppText.heading(20, color: earned ? AppColors.navy : AppColors.navySoft)),
          Text(earned ? 'Didapat' : sub,
              textAlign: TextAlign.center,
              style: AppText.bodyText(14, color: earned ? const Color(0xFF2F7D45) : AppColors.navySoft)),
        ]),
      );
}
