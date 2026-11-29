import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../domain/models.dart';
import '../state/app_state.dart';

/// Peta perjalanan vertikal: level 1 di bawah, level 10 di atas, dihubungkan jalan berkelok.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _step = 190.0;
  static const _top = 130.0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(appProvider);
      final target = _yFor(s.currentLevel) - 300;
      if (_scroll.hasClients) {
        _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _yFor(int level) => _top + (10 - level) * _step;
  bool _left(int level) => level.isOdd;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider);
    final levels = ref.watch(contentProvider).levels;
    final height = _top + 10 * _step + 80;

    return Scaffold(
      backgroundColor: const Color(0xFF9ED8F0),
      body: SafeArea(
        child: Stack(children: [
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            return SingleChildScrollView(
              controller: _scroll,
              child: SizedBox(
                width: w,
                height: height,
                child: Stack(children: [
                  Positioned.fill(child: CustomPaint(painter: _PathPainter(w, _yFor, _left))),
                  for (final lv in levels) _node(context, lv, s, w),
                ]),
              ),
            );
          }),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF9ED8F0), Color(0xFF9ED8F0), Color(0x009ED8F0)],
                ),
              ),
              child: Row(children: [
                SquareIconButton(
                    icon: Icons.arrow_back_rounded,
                    label: 'Kembali ke beranda',
                    edge: const Color(0xFF6FB7D6),
                    onPressed: () => context.go('/home')),
                const SizedBox(width: 14),
                Expanded(child: Text('Peta Mathland', style: AppText.title(30))),
                StarCounter(stars: s.stars),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _node(BuildContext context, LevelInfo lv, AppState s, double w) {
    final done = s.completed.contains(lv.id);
    final open = s.isUnlocked(lv.id);
    final current = open && !done;
    final cx = _left(lv.id) ? w * 0.3 : w * 0.7;
    final y = _yFor(lv.id);
    const iw = 220.0;
    const ih = 136.0;

    Widget island = ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: Image.asset(Assets.region(lv.region), width: iw, height: ih, fit: BoxFit.cover),
    );
    if (!open) {
      island = Opacity(
        opacity: 0.7,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.33, 0.33, 0.33, 0, 20, //
            0.33, 0.33, 0.33, 0, 20, //
            0.33, 0.33, 0.33, 0, 20, //
            0, 0, 0, 1, 0,
          ]),
          child: island,
        ),
      );
    }

    return Positioned(
      left: cx - iw / 2 - 6,
      top: y - ih / 2,
      width: iw + 12,
      height: ih + 70,
      child: Semantics(
        button: open,
        label: open ? 'Level ${lv.id}, ${lv.world}' : 'Level ${lv.id} terkunci',
        child: GestureDetector(
          onTap: open ? () => context.go('/level/${lv.id}') : null,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.white, width: 6),
                boxShadow: [
                  if (current) const BoxShadow(color: Color(0x73FF9B72), spreadRadius: 10),
                  const BoxShadow(color: Color(0x2E34445D), offset: Offset(0, 6)),
                ],
              ),
              child: island,
            ),
            Positioned(
              top: ih / 2 - 34,
              child: _Badge(level: lv.id, done: done, open: open, current: current),
            ),
            if (done)
              Positioned(top: ih / 2 - 50, right: iw / 2 - 60, child: Image.asset(Assets.star, width: 44)),
            if (current)
              Positioned(
                top: -38,
                right: -8,
                child: FaceBadge(asset: Assets.face(s.avatar), size: 76),
              ),
            Positioned(
              top: ih + 18,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [BoxShadow(color: Color(0x2634445D), offset: Offset(0, 3))],
                ),
                child: Text(lv.world, style: AppText.heading(18, color: open ? AppColors.navy : AppColors.navySoft)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int level;
  final bool done;
  final bool open;
  final bool current;
  const _Badge({required this.level, required this.done, required this.open, required this.current});

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.forestGreen : (current ? AppColors.coral : AppColors.lockedGray);
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
      alignment: Alignment.center,
      child: open
          ? Text('$level', style: AppText.number(30))
          : const Icon(Icons.lock_rounded, color: AppColors.navySoft, size: 28, semanticLabel: 'Terkunci'),
    );
  }
}

class _PathPainter extends CustomPainter {
  final double w;
  final double Function(int) yFor;
  final bool Function(int) left;
  _PathPainter(this.w, this.yFor, this.left);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    Offset pt(int l) => Offset(left(l) ? w * 0.3 : w * 0.7, yFor(l));
    path.moveTo(pt(1).dx, pt(1).dy + 120);
    path.lineTo(pt(1).dx, pt(1).dy);
    for (var l = 2; l <= 10; l++) {
      final a = pt(l - 1);
      final b = pt(l);
      final midY = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFF1CF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.w != w;
}
