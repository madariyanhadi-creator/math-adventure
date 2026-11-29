import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/assets.dart';
import '../../app/theme.dart';
import '../../domain/models.dart';

/// Menggambar bentuk geometri dengan tepi gelap lembut, mengikuti gaya ilustrasi.
class ShapeView extends StatelessWidget {
  final ShapeItem shape;
  final double size;
  final bool glow;
  const ShapeView({super.key, required this.shape, this.size = 80, this.glow = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ShapePainter(shape.kind, Color(shape.color), shape.size, glow),
          child: Semantics(label: shapeNames[shape.kind]),
        ),
      );
}

class _ShapePainter extends CustomPainter {
  final ShapeKind kind;
  final Color color;
  final double scale;
  final bool glow;
  _ShapePainter(this.kind, this.color, this.scale, this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) * scale * 0.86;
    final c = Offset(size.width / 2, size.height / 2);
    final path = Path();
    switch (kind) {
      case ShapeKind.circle:
        path.addOval(Rect.fromCircle(center: c, radius: s / 2));
      case ShapeKind.square:
        path.addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: s, height: s), Radius.circular(s * 0.1)));
      case ShapeKind.rectangle:
        path.addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: s, height: s * 0.58), Radius.circular(s * 0.08)));
      case ShapeKind.triangle:
        path
          ..moveTo(c.dx, c.dy - s / 2)
          ..lineTo(c.dx + s / 2, c.dy + s * 0.42)
          ..lineTo(c.dx - s / 2, c.dy + s * 0.42)
          ..close();
      case ShapeKind.star:
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? s / 2 : s / 4.4;
          final a = -math.pi / 2 + i * math.pi / 5;
          final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
    }
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.lavender
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF5B3A29)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ShapePainter o) =>
      o.kind != kind || o.color != color || o.scale != scale || o.glow != glow;
}

/// Lencana angka kecil untuk petunjuk "hitung bersama".
class CountBadge extends StatelessWidget {
  final int n;
  final double size;
  const CountBadge(this.n, {super.key, this.size = 30});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.lavender,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Text('$n', style: AppText.number(size * 0.55)),
      );
}

/// Sekelompok benda (apel, bunga, dan seterusnya). Benda "pergi" dibuat pudar, tanpa tanda silang.
class ObjectGroupView extends StatelessWidget {
  final ObjectGroup group;
  final double itemSize;
  final bool showNumbers;
  final bool singleRow;
  final int seed;
  const ObjectGroupView({
    super.key,
    required this.group,
    this.itemSize = 64,
    this.showNumbers = false,
    this.singleRow = false,
    this.seed = 0,
  });

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    var counter = 0;
    for (var i = 0; i < group.count; i++) {
      final faded = i >= group.count - group.faded;
      if (!faded) counter++;
      items.add(SizedBox(
        width: itemSize,
        height: itemSize,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: Opacity(
              opacity: faded ? 0.22 : 1,
              child: Image.asset(Assets.object(group.object), fit: BoxFit.contain),
            ),
          ),
          if (showNumbers && !faded) Positioned(top: -10, right: -6, child: CountBadge(counter)),
        ]),
      ));
    }
    if (singleRow) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        for (final w in items) Padding(padding: const EdgeInsets.all(3), child: w),
      ]);
    }
    return Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 14,
      children: items,
    );
  }
}

/// Bagian visual soal di dalam kartu soal.
class QuestionVisualView extends StatelessWidget {
  final Question question;
  final bool hint;
  const QuestionVisualView({super.key, required this.question, required this.hint});

  @override
  Widget build(BuildContext context) {
    final v = question.visual;
    final countHint = hint && question.hint.kind == HintKind.countAlong;
    switch (v) {
      case NoVisual():
        return const SizedBox.shrink();
      case GroupsVisual():
        final groups = v.groups.isEmpty && hint ? v.hintGroups : v.groups;
        final total = groups.fold<int>(0, (a, g) => a + g.count);
        final size = total > 8 ? 52.0 : (total > 5 ? 64.0 : 84.0);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (v.equation != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(v.equation!, style: AppText.number(56)),
            ),
          if (groups.length == 1)
            ObjectGroupView(group: groups.first, itemSize: size, showNumbers: countHint)
          else if (groups.length == 2)
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                _Bubble(child: ObjectGroupView(group: groups[0], itemSize: size * 0.85, showNumbers: countHint)),
                Text(v.operator ?? '+', style: AppText.number(48, color: AppColors.adventureBlue)),
                _Bubble(
                  child: ObjectGroupView(
                    group: groups[1],
                    itemSize: size * 0.85,
                    showNumbers: false,
                  ),
                ),
              ],
            ),
          if (countHint && groups.length == 2)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('Lanjutkan hitungan dari ${groups[0].count}…',
                  style: AppText.bodyText(16, color: AppColors.navySoft)),
            ),
        ]);
      case SequenceVisual():
        final hole = v.numbers.indexOf(null);
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < v.numbers.length; i++)
              _NumberTile(
                number: v.numbers[i],
                highlight: hint && hole >= 0 && (i == hole - 1 || i == hole + 1),
                big: v.numbers.length == 1,
              ),
          ],
        );
      case PatternVisual():
        final unit = _unitLength(v.items);
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 10,
          children: [
            for (var i = 0; i < v.items.length; i++)
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: hint && i < unit ? const Color(0xFFF1ECFC) : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  border: v.items[i] == null
                      ? Border.all(color: AppColors.lavender, width: 4)
                      : null,
                ),
                alignment: Alignment.center,
                child: v.items[i] == null
                    ? Text('?', style: AppText.number(40, color: AppColors.lavenderDeep))
                    : ShapeView(shape: v.items[i]!, size: 60),
              ),
          ],
        );
    }
  }

  static int _unitLength(List<ShapeItem?> items) {
    final known = items.whereType<ShapeItem>().toList();
    for (var k = 1; k <= 4; k++) {
      var ok = true;
      for (var i = k; i < known.length; i++) {
        if (known[i].kind != known[i - k].kind || known[i].color != known[i - k].color) {
          ok = false;
          break;
        }
      }
      if (ok) return k;
    }
    return 2;
  }
}

class _Bubble extends StatelessWidget {
  final Widget child;
  const _Bubble({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 230),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFF3FAFD), borderRadius: BorderRadius.circular(24)),
        child: child,
      );
}

class _NumberTile extends StatelessWidget {
  final int? number;
  final bool highlight;
  final bool big;
  const _NumberTile({required this.number, required this.highlight, this.big = false});

  @override
  Widget build(BuildContext context) {
    final s = big ? 130.0 : 88.0;
    final empty = number == null;
    return Container(
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: empty ? Colors.transparent : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: empty ? AppColors.lavender : (highlight ? AppColors.lavender : const Color(0xFFD8E3EC)),
          width: empty || highlight ? 4 : 3,
        ),
      ),
      child: Text(empty ? '?' : '$number',
          style: AppText.number(big ? 84 : 48, color: empty ? AppColors.lavenderDeep : AppColors.navy)),
    );
  }
}
