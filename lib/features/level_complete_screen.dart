import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class LevelResult {
  final bool completed;
  final bool isNewReward;
  final int slotsCorrect;
  const LevelResult({required this.completed, required this.isNewReward, required this.slotsCorrect});
}

class LevelCompleteScreen extends ConsumerStatefulWidget {
  final int levelId;
  final LevelResult result;
  const LevelCompleteScreen({super.key, required this.levelId, required this.result});
  @override
  ConsumerState<LevelCompleteScreen> createState() => _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends ConsumerState<LevelCompleteScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lv = ref.read(contentProvider).level(widget.levelId);
      final voice = ref.read(voiceProvider);
      if (widget.result.completed) {
        voice.speak('Misi selesai! Kamu berhasil menyelesaikan ${lv.world}!');
        final s = ref.read(appProvider);
        if (s.completed.length >= 5 && !s.settings.halfwayShown && mounted) {
          await ref.read(appProvider.notifier).markHalfwayShown();
          if (mounted) _showHalfway();
        }
      } else {
        voice.speak('Ayo coba lagi bersama! Kamu pasti bisa.');
      }
    });
  }

  void _showHalfway() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(Assets.crown, width: 140),
            const SizedBox(height: 12),
            Text('Setengah perjalanan!', style: AppText.title(30)),
            const SizedBox(height: 8),
            Text('Kamu sudah mengumpulkan 5 bintang ajaib. Tinggal 5 lagi menuju Juara Mathland!',
                textAlign: TextAlign.center, style: AppText.bodyText(18)),
            const SizedBox(height: 20),
            BigButton(label: 'Hore!', height: 64, fontSize: 24, onPressed: () => Navigator.of(ctx).pop()),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider);
    final lv = ref.watch(contentProvider).level(widget.levelId);
    final r = widget.result;
    final champion = s.completed.length >= 10;

    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Image.asset(Assets.region(lv.region), fit: BoxFit.cover)),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x40FFF7E8), Color(0x26FFF7E8), Color(0xEBFFF7E8)],
                stops: [0, 0.35, 0.62],
              ),
            ),
          ),
        ),
        if (r.completed) const Positioned.fill(child: IgnorePointer(child: _Confetti())),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: r.completed ? _completed(context, s, lv.world, lv.sticker, lv.stickerName, r, champion) : _tryAgain(context, s, r),
          ),
        ),
      ]),
    );
  }

  Widget _completed(BuildContext context, AppState s, String world, String sticker, String stickerName,
      LevelResult r, bool champion) {
    return Column(children: [
      Text('Misi Selesai!',
          style: AppText.title(46).copyWith(shadows: const [Shadow(color: Colors.white, offset: Offset(0, 3))])),
      const SizedBox(height: 8),
      SizedBox(
        height: 300,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 260,
            height: 260,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color(0xF2FFE796), Color(0x80FFD76A), Color(0x00FFD76A)]),
            ),
          ),
          Image.asset(Assets.star, width: 180),
          Positioned(left: 0, bottom: 0, child: Image.asset(Assets.poseCelebrate(s.avatar), height: 240)),
        ]),
      ),
      SoftCard(
        color: AppColors.cream,
        child: Text('Kamu berhasil menyelesaikan $world!', textAlign: TextAlign.center, style: AppText.heading(24)),
      ),
      const SizedBox(height: 20),
      if (r.isNewReward)
        Row(children: [
          _RewardTile(image: Assets.star, label: '1 Magic Star'),
          const SizedBox(width: 14),
          _RewardTile(image: Assets.medal, label: '1 Stamp Pencapaian'),
          const SizedBox(width: 14),
          _RewardTile(image: Assets.sticker(sticker), label: 'Stiker $stickerName'),
        ])
      else
        Text('Hadiah dunia ini sudah tersimpan di Buku Stiker. Latihanmu tetap dihitung!',
            textAlign: TextAlign.center, style: AppText.bodyText(17, color: AppColors.navySoft)),
      const SizedBox(height: 20),
      if (!champion && widget.levelId < 10)
        Text('Dunia berikutnya sudah terbuka di peta!',
            textAlign: TextAlign.center, style: AppText.bodyText(17, color: AppColors.navySoft)),
      const SizedBox(height: 16),
      if (champion)
        BigButton(
          label: 'Lihat Sertifikat',
          icon: Icons.workspace_premium_rounded,
          color: AppColors.sunshine,
          edge: AppColors.sunshineDeep,
          onPressed: () => context.go('/certificate'),
        )
      else
        BigButton(label: 'Lanjut Petualangan', icon: Icons.arrow_forward_rounded, onPressed: () => context.go('/map')),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => context.go('/home'),
        style: TextButton.styleFrom(minimumSize: const Size(200, 56)),
        child: Text('Kembali ke Beranda', style: AppText.bodyText(17)),
      ),
    ]);
  }

  Widget _tryAgain(BuildContext context, AppState s, LevelResult r) {
    return Column(children: [
      const SizedBox(height: 40),
      FaceBadge(asset: Assets.expression(s.avatar, Expr.encourage), size: 200),
      const SizedBox(height: 24),
      Text('Ayo coba lagi bersama!', textAlign: TextAlign.center, style: AppText.title(36)),
      const SizedBox(height: 10),
      Text('Kamu sudah benar ${r.slotsCorrect} dari 5. Sedikit lagi pasti bisa!',
          textAlign: TextAlign.center, style: AppText.bodyText(19, color: AppColors.navySoft)),
      const SizedBox(height: 8),
      Text('Bintang dan stiker yang sudah kamu kumpulkan tetap aman.',
          textAlign: TextAlign.center, style: AppText.bodyText(16, color: AppColors.navySoft)),
      const SizedBox(height: 40),
      BigButton(label: 'Main Lagi', icon: Icons.replay_rounded, onPressed: () => context.go('/play/${widget.levelId}')),
      const SizedBox(height: 14),
      BigButton.secondary(label: 'Ke Peta', onPressed: () => context.go('/map')),
    ]);
  }
}

class _RewardTile extends StatelessWidget {
  final String image;
  final String label;
  const _RewardTile({required this.image, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(
        child: SoftCard(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
          child: Column(children: [
            Image.asset(image, height: 90, fit: BoxFit.contain),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: AppText.bodyText(15, weight: FontWeight.w800)),
          ]),
        ),
      );
}

/// Konfeti ringan: sekali jatuh, tidak berulang, supaya tidak mengganggu.
class _Confetti extends StatefulWidget {
  const _Confetti();
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..forward();
  final _pieces = List.generate(28, (i) {
    final r = Random(i);
    return (x: r.nextDouble(), delay: r.nextDouble() * 0.4, rot: r.nextDouble() * 6, color: _colors[i % _colors.length]);
  });
  static const _colors = [AppColors.coral, AppColors.lavender, AppColors.adventureBlue, AppColors.sunshine, AppColors.forestGreen];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => LayoutBuilder(
          builder: (context, c) => Stack(children: [
            for (final p in _pieces)
              Positioned(
                left: p.x * c.maxWidth,
                top: ((_c.value - p.delay).clamp(0.0, 1.0)) * c.maxHeight * 0.7 - 20,
                child: Opacity(
                  opacity: (1 - _c.value).clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: p.rot + _c.value * 4,
                    child: Container(width: 12, height: 20, decoration: BoxDecoration(color: p.color, borderRadius: BorderRadius.circular(3))),
                  ),
                ),
              ),
          ]),
        ),
      );
}
