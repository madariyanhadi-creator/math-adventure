import 'package:flutter/material.dart';

import '../../app/assets.dart';
import '../../app/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import 'visuals.dart';

/// Parameter bersama untuk semua tipe interaksi.
class InteractionProps {
  final Question q;
  final bool hint; // petunjuk visual aktif
  final bool reveal; // tunjukkan jawaban (setelah 3 percobaan)
  final bool locked; // sedang menampilkan umpan balik
  final ValueChanged<AnswerPayload> onSubmit;
  const InteractionProps({
    required this.q,
    required this.hint,
    required this.reveal,
    required this.locked,
    required this.onSubmit,
  });
}

Widget buildInteraction(InteractionProps p, {Key? key}) => switch (p.q.interaction) {
      InteractionType.choice => ChoiceInteraction(p, key: key),
      InteractionType.tapSelect => TapSelectInteraction(p, key: key),
      InteractionType.dragDrop => DragDropInteraction(p, key: key),
      InteractionType.order => OrderInteraction(p, key: key),
      InteractionType.match => MatchInteraction(p, key: key),
    };

BoxDecoration _cardDeco({required bool selected, required bool correct, required bool glow}) {
  final border = correct
      ? AppColors.forestGreen
      : selected
          ? AppColors.lavender
          : glow
              ? AppColors.lavender
              : const Color(0xFFD8E3EC);
  final bg = correct ? const Color(0xFFE7F6EA) : (selected ? const Color(0xFFF4F1FC) : Colors.white);
  final edge = correct ? AppColors.greenDeep : (selected ? AppColors.lavender : const Color(0xFFD8E3EC));
  return BoxDecoration(
    color: bg,
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: border, width: correct || selected || glow ? 5 : 4),
    boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 7))],
  );
}

class _DoneButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const _DoneButton({required this.onPressed});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: SizedBox(
          width: 260,
          child: BigButton(
            label: 'Selesai',
            icon: Icons.check_rounded,
            color: AppColors.forestGreen,
            edge: AppColors.greenDeep,
            height: 68,
            fontSize: 24,
            onPressed: onPressed,
          ),
        ),
      );
}

// ---------------------------------------------------------------- pilihan ganda

class ChoiceInteraction extends StatefulWidget {
  final InteractionProps p;
  const ChoiceInteraction(this.p, {super.key});
  @override
  State<ChoiceInteraction> createState() => _ChoiceInteractionState();
}

class _ChoiceInteractionState extends State<ChoiceInteraction> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final correctId = (p.q.answer as OptionAnswer).optionId;
    final opts = p.q.options;
    final isGroups = opts.isNotEmpty && opts.first.group != null;
    final compareRows = isGroups && p.q.topic == Topics.comparison;
    final countHint = p.hint && p.q.hint.kind == HintKind.countAlong;

    Widget option(AnswerOption o, double w, double h) {
      final selected = _picked == o.id;
      final isCorrect = p.reveal && o.id == correctId;
      final glow = p.hint && p.q.hint.kind == HintKind.highlightTarget && o.id == correctId;
      Widget content;
      if (o.number != null) {
        content = Text('${o.number}', style: AppText.number(h * 0.5));
      } else if (o.group != null) {
        content = compareRows
            ? FittedBox(
                child: ObjectGroupView(group: o.group!, itemSize: 54, singleRow: true, showNumbers: p.hint))
            : ObjectGroupView(group: o.group!, itemSize: o.group!.count > 4 ? 38 : 48, showNumbers: countHint);
      } else {
        content = ShapeView(shape: o.shape!, size: h * 0.72, glow: glow);
      }
      return Semantics(
        button: true,
        label: o.number != null ? 'Jawaban ${o.number}' : 'Pilihan',
        child: GestureDetector(
          onTap: p.locked
              ? null
              : () {
                  setState(() => _picked = o.id);
                  p.onSubmit(OptionPayload(o.id));
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: w,
            height: h,
            padding: const EdgeInsets.all(8),
            alignment: compareRows ? Alignment.centerLeft : Alignment.center,
            decoration: _cardDeco(selected: selected, correct: isCorrect, glow: glow && !selected),
            child: content,
          ),
        ),
      );
    }

    return LayoutBuilder(builder: (context, c) {
      if (compareRows) {
        return Column(children: [
          for (final o in opts)
            Padding(padding: const EdgeInsets.only(bottom: 16), child: option(o, c.maxWidth, 92)),
        ]);
      }
      final n = opts.length;
      final gap = 20.0;
      final w = ((c.maxWidth - gap * (n - 1)) / n).clamp(100.0, isGroups ? 220.0 : 160.0);
      final h = isGroups ? 170.0 : w;
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: gap,
        runSpacing: gap,
        children: [for (final o in opts) option(o, w, h)],
      );
    });
  }
}

// ---------------------------------------------------------------- ketuk untuk memilih

class TapSelectInteraction extends StatefulWidget {
  final InteractionProps p;
  const TapSelectInteraction(this.p, {super.key});
  @override
  State<TapSelectInteraction> createState() => _TapSelectInteractionState();
}

class _TapSelectInteractionState extends State<TapSelectInteraction> {
  final List<String> _selected = [];

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final targetIds = switch (p.q.answer) {
      IdSetAnswer(:final ids) => ids,
      _ => const <String>{},
    };
    final revealCount = switch (p.q.answer) {
      CountAnswer(:final count) => count,
      _ => 0,
    };
    final size = p.q.items.length > 8 ? 96.0 : 112.0;
    return Column(children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 14,
        children: [
          for (var i = 0; i < p.q.items.length; i++)
            _tile(p, p.q.items[i], i, size, targetIds, revealCount),
        ],
      ),
      _DoneButton(
        onPressed: p.locked || _selected.isEmpty ? null : () => p.onSubmit(IdSetPayload(_selected.toSet())),
      ),
    ]);
  }

  Widget _tile(InteractionProps p, SelectableItem it, int index, double size, Set<String> targets, int revealCount) {
    final order = _selected.indexOf(it.id);
    final selected = order >= 0;
    final glow = (p.hint && p.q.hint.kind == HintKind.highlightTarget && targets.contains(it.id)) ||
        (p.reveal && (targets.contains(it.id) || index < revealCount));
    return Semantics(
      button: true,
      selected: selected,
      label: it.shape != null ? shapeNames[it.shape!.kind] : objectNames[it.object],
      child: GestureDetector(
        onTap: p.locked
            ? null
            : () => setState(() {
                  if (selected) {
                    _selected.remove(it.id);
                  } else {
                    _selected.add(it.id);
                  }
                }),
        child: AnimatedScale(
          scale: selected ? 1.08 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: size,
            height: size,
            decoration: _cardDeco(selected: selected, correct: false, glow: glow),
            padding: const EdgeInsets.all(10),
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: it.shape != null
                    ? ShapeView(shape: it.shape!, size: size - 20)
                    : Image.asset(Assets.object(it.object!), fit: BoxFit.contain),
              ),
              if (selected && p.hint && p.q.hint.kind == HintKind.countAlong)
                Positioned(top: -16, right: -12, child: CountBadge(order + 1, size: 34)),
              if (selected && !(p.hint && p.q.hint.kind == HintKind.countAlong))
                const Positioned(
                  top: -14,
                  right: -10,
                  child: Icon(Icons.check_circle_rounded, color: AppColors.lavenderDeep, size: 30),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- seret ke keranjang

class DragDropInteraction extends StatefulWidget {
  final InteractionProps p;
  const DragDropInteraction(this.p, {super.key});
  @override
  State<DragDropInteraction> createState() => _DragDropInteractionState();
}

class _DragDropInteractionState extends State<DragDropInteraction> {
  final List<String> _inBasket = [];
  bool _hover = false;

  void _put(String id) {
    if (widget.p.locked || _inBasket.contains(id)) return;
    setState(() => _inBasket.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final outside = p.q.items.where((i) => !_inBasket.contains(i.id)).toList();
    final countHint = p.hint;
    const size = 84.0;
    Widget object(SelectableItem it) => Image.asset(Assets.object(it.object!), width: size, height: size);

    return Column(children: [
      SizedBox(
        height: 200,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final it in outside)
              Draggable<String>(
                data: it.id,
                maxSimultaneousDrags: p.locked ? 0 : 1,
                feedback: Material(color: Colors.transparent, child: Transform.scale(scale: 1.15, child: object(it))),
                childWhenDragging: Opacity(opacity: 0.25, child: object(it)),
                child: GestureDetector(
                  // Ketuk juga bisa, untuk anak yang belum lancar menyeret.
                  onTap: () => _put(it.id),
                  child: Semantics(button: true, label: 'Masukkan ${objectNames[it.object]}', child: object(it)),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      DragTarget<String>(
        onWillAcceptWithDetails: (d) {
          setState(() => _hover = true);
          return !p.locked;
        },
        onLeave: (_) => setState(() => _hover = false),
        onAcceptWithDetails: (d) {
          _hover = false;
          _put(d.data);
        },
        builder: (context, cand, rej) => AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 190),
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
          decoration: BoxDecoration(
            color: _hover ? const Color(0xFFFFE9C2) : const Color(0xFFF6E3C3),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(60)),
            border: Border.all(color: const Color(0xFFB9895A), width: 6),
          ),
          child: Column(children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < _inBasket.length; i++)
                  GestureDetector(
                    onTap: p.locked ? null : () => setState(() => _inBasket.removeAt(i)),
                    child: SizedBox(
                      width: 70,
                      height: 70,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned.fill(
                          child: Image.asset(
                            Assets.object(p.q.items.firstWhere((x) => x.id == _inBasket[i]).object!),
                            fit: BoxFit.contain,
                          ),
                        ),
                        if (countHint) Positioned(top: -10, right: -8, child: CountBadge(i + 1)),
                      ]),
                    ),
                  ),
              ],
            ),
            if (_inBasket.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text('Keranjang', style: AppText.heading(22, color: const Color(0xFF8A5A3B))),
              ),
          ]),
        ),
      ),
      _DoneButton(onPressed: p.locked ? null : () => p.onSubmit(CountPayload(_inBasket.length))),
    ]);
  }
}

// ---------------------------------------------------------------- mengurutkan

class OrderInteraction extends StatefulWidget {
  final InteractionProps p;
  const OrderInteraction(this.p, {super.key});
  @override
  State<OrderInteraction> createState() => _OrderInteractionState();
}

class _OrderInteractionState extends State<OrderInteraction> {
  final List<String> _placed = [];

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final answer = (p.q.answer as OrderAnswer).ids;
    final remaining = p.q.items.where((i) => !_placed.contains(i.id)).toList();
    final nextCorrect = _placed.length < answer.length ? answer[_placed.length] : null;
    final n = p.q.items.length;
    final size = n > 4 ? 92.0 : 110.0;

    Widget card(SelectableItem it, {bool glow = false, bool placed = false}) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: _cardDeco(selected: placed, correct: false, glow: glow),
          child: it.number != null
              ? Text('${it.number}', style: AppText.number(size * 0.5))
              : ShapeView(shape: it.shape!, size: size - 18),
        );

    final shown = p.reveal ? <String>[] : _placed;
    return Column(children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final it in (p.reveal ? <SelectableItem>[] : remaining))
            GestureDetector(
              onTap: p.locked
                  ? null
                  : () {
                      setState(() => _placed.add(it.id));
                      if (_placed.length == n) p.onSubmit(OrderPayload(List.of(_placed)));
                    },
              child: Semantics(
                  button: true,
                  label: it.number != null ? 'Angka ${it.number}' : 'Bentuk',
                  child: card(it, glow: p.hint && it.id == nextCorrect)),
            ),
        ],
      ),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.arrow_forward_rounded, color: AppColors.navySoft.withValues(alpha: 0.6)),
        const SizedBox(width: 6),
        Text('kecil ke besar', style: AppText.bodyText(15, color: AppColors.navySoft)),
      ]),
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var i = 0; i < n; i++)
            Builder(builder: (_) {
              final ids = p.reveal ? answer : shown;
              if (i < ids.length) {
                final it = p.q.items.firstWhere((x) => x.id == ids[i]);
                return GestureDetector(
                  onTap: p.locked || p.reveal ? null : () => setState(() => _placed.removeRange(i, _placed.length)),
                  child: card(it, placed: true),
                );
              }
              return Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.lavender, width: 4),
                ),
              );
            }),
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------- mencocokkan

class MatchInteraction extends StatefulWidget {
  final InteractionProps p;
  const MatchInteraction(this.p, {super.key});
  @override
  State<MatchInteraction> createState() => _MatchInteractionState();
}

class _MatchInteractionState extends State<MatchInteraction> {
  static const _pairColors = [Color(0xFF65B9E8), Color(0xFFFF9B72), Color(0xFF79C98A), Color(0xFFB9A5E8)];
  String? _activeLeft;
  final Map<String, String> _pairs = {};

  void _tapRight(String rightId) {
    final left = _activeLeft;
    if (left == null || widget.p.locked) return;
    setState(() {
      _pairs.removeWhere((k, v) => v == rightId);
      _pairs[left] = rightId;
      _activeLeft = null;
    });
    if (_pairs.length == widget.p.q.leftOptions.length) {
      widget.p.onSubmit(PairsPayload(Map.of(_pairs)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final expected = (p.q.answer as PairsAnswer).pairs;
    final pairs = p.reveal ? expected : _pairs;
    Color? colorOfLeft(String id) {
      final i = p.q.leftOptions.indexWhere((o) => o.id == id);
      return pairs.containsKey(id) ? _pairColors[i % _pairColors.length] : null;
    }

    Color? colorOfRight(String id) {
      final left = pairs.entries.where((e) => e.value == id).map((e) => e.key).firstOrNull;
      return left == null ? null : colorOfLeft(left);
    }

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        for (final o in p.q.leftOptions)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: GestureDetector(
              onTap: p.locked
                  ? null
                  : () => setState(() {
                        _pairs.remove(o.id);
                        _activeLeft = o.id;
                      }),
              child: Container(
                width: 110,
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _activeLeft == o.id ? const Color(0xFFF4F1FC) : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                      color: colorOfLeft(o.id) ?? (_activeLeft == o.id ? AppColors.lavender : const Color(0xFFD8E3EC)),
                      width: 5),
                ),
                child: Text('${o.number}', style: AppText.number(56)),
              ),
            ),
          ),
      ]),
      const SizedBox(width: 20),
      Expanded(
        child: Column(children: [
          for (final o in p.q.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () => _tapRight(o.id),
                child: Container(
                  height: 110,
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: colorOfRight(o.id) ?? const Color(0xFFD8E3EC), width: 5),
                  ),
                  child: FittedBox(
                    child: ObjectGroupView(group: o.group!, itemSize: 54, singleRow: true, showNumbers: p.hint),
                  ),
                ),
              ),
            ),
        ]),
      ),
    ]);
  }
}
