import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _i = 0;
  static const _messages = [
    'Selamat datang di Mathland!',
    'Jelajahi dunia dan selesaikan misi matematika!',
    'Kumpulkan bintang dan jadilah Juara Mathland!',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  void _speak() => ref.read(voiceProvider).speak(_messages[_i]);

  void _next() {
    if (_i < 2) {
      setState(() => _i++);
      _speak();
    } else {
      context.go('/character');
    }
  }

  Widget _illustration() {
    switch (_i) {
      case 0:
        return Stack(alignment: Alignment.bottomCenter, children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 10, 40, 140),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: Image.asset(Assets.region('10_magic_castle.png'), fit: BoxFit.cover),
              ),
            ),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Image.asset(Assets.poseMain('boy'), height: 380, fit: BoxFit.contain)),
            Expanded(child: Image.asset(Assets.poseMain('girl'), height: 360, fit: BoxFit.contain)),
          ]),
        ]);
      case 1:
        return Column(children: [
          Expanded(
            child: Row(children: [
              for (final r in ['01_number_garden.png', '03_number_bridge.png', '09_number_space.png'])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset(Assets.region(r), fit: BoxFit.cover, height: 170),
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(flex: 2, child: Image.asset(Assets.poseRun('boy'), fit: BoxFit.contain)),
        ]);
      default:
        return Stack(alignment: Alignment.center, children: [
          Container(
            width: 340,
            height: 340,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color(0xF2FFE796), Color(0x00FFD76A)]),
            ),
          ),
          Image.asset(Assets.poseCelebrate('girl'), height: 330, fit: BoxFit.contain),
          Positioned(left: 40, bottom: 30, child: Image.asset(Assets.sticker('sticker_flower.png'), width: 100)),
          Positioned(right: 40, bottom: 30, child: Image.asset(Assets.trophy, width: 120)),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.skyBlue, AppColors.cream],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: () => context.go('/character'),
                  style: TextButton.styleFrom(minimumSize: const Size(96, 56)),
                  child: Text('Lewati', style: AppText.bodyText(18)),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(key: ValueKey(_i), child: _illustration()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(_messages[_i], textAlign: TextAlign.center, style: AppText.title(34)),
            ),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var n = 0; n < 3; n++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: n == _i ? 40 : 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: n == _i ? AppColors.coral : const Color(0xFFC9D9E4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: SizedBox(
                width: double.infinity,
                child: BigButton(label: _i < 2 ? 'Lanjut' : 'Ayo Mulai!', onPressed: _next),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
