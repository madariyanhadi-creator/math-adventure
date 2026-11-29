import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), _go);
  }

  void _go() {
    if (!mounted) return;
    final s = ref.read(appProvider);
    context.go(s.profile != null && s.settings.onboardingDone ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _go,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8FD0F0), AppColors.skyBlue, AppColors.cream],
            ),
          ),
          child: SafeArea(
            child: Column(children: [
              const Spacer(flex: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Image.asset(Assets.logo, fit: BoxFit.contain),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.sunshine,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [BoxShadow(color: AppColors.sunshineDeep, offset: Offset(0, 5))],
                ),
                child: Text('Petualangan kecil, penemuan besar!', style: AppText.title(22)),
              ),
              const Spacer(),
              Expanded(
                flex: 6,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Image.asset(Assets.poseMain('boy'), fit: BoxFit.contain)),
                  Expanded(child: Image.asset(Assets.poseMain('girl'), fit: BoxFit.contain)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(120, 20, 120, 28),
                child: Column(children: [
                  const _LoadingBar(),
                  const SizedBox(height: 8),
                  Text('Menyiapkan petualangan…', style: AppText.bodyText(15, color: AppColors.navySoft)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _LoadingBar extends StatefulWidget {
  const _LoadingBar();
  @override
  State<_LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<_LoadingBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => ProgressPill(value: _c.value, color: AppColors.coral, height: 14),
      );
}
