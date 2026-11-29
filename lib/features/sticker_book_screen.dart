import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class StickerBookScreen extends ConsumerWidget {
  const StickerBookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final levels = ref.watch(contentProvider).levels;
    final owned = {for (final r in s.rewards) r.levelId};

    return Scaffold(
      backgroundColor: const Color(0xFFF3E2C7),
      body: SafeArea(
        child: Column(children: [
          ScreenHeader(
            title: 'Buku Stiker',
            onBack: () => context.go('/home'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
              child: Text('${owned.length} / 10', style: AppText.title(22)),
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFFC98B55), width: 6),
                boxShadow: const [BoxShadow(color: Color(0xFFA86E3F), offset: Offset(0, 8))],
              ),
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 14,
                childAspectRatio: 0.78,
                children: [
                  for (final lv in levels)
                    _Slot(
                      image: Assets.sticker(lv.sticker),
                      owned: owned.contains(lv.id),
                      name: lv.stickerName,
                      world: lv.world,
                      tilt: lv.id.isEven ? 0.05 : -0.05,
                    ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  final String image;
  final bool owned;
  final String name;
  final String world;
  final double tilt;
  const _Slot({required this.image, required this.owned, required this.name, required this.world, required this.tilt});

  @override
  Widget build(BuildContext context) => Semantics(
        label: owned ? 'Stiker $name dari $world' : 'Stiker $world belum terkumpul',
        child: Column(children: [
          Expanded(
            child: Transform.rotate(
              angle: owned ? tilt : 0,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: owned ? Colors.white : const Color(0xFFF6EBD8),
                  borderRadius: BorderRadius.circular(30),
                  border: owned ? null : Border.all(color: const Color(0xFFE0CDAE), width: 3),
                  boxShadow: owned ? const [BoxShadow(color: Color(0xFFE6D3B4), offset: Offset(0, 5))] : null,
                ),
                child: owned
                    ? Image.asset(image, fit: BoxFit.contain)
                    : Opacity(
                        opacity: 0.12,
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
                          child: Image.asset(image, fit: BoxFit.contain),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(owned ? '$name · $world' : world,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppText.bodyText(13, weight: FontWeight.w800, color: owned ? AppColors.navy : AppColors.navySoft)),
        ]),
      );
}
