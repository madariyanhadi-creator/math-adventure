import 'package:flutter/material.dart';

import '../app/assets.dart';
import '../app/theme.dart';

/// Tombol utama: pill coral dengan tepi 3D yang hilang saat ditekan.
class BigButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color edge;
  final IconData? icon;
  final double height;
  final double fontSize;
  final bool outlined;

  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.coral,
    this.edge = AppColors.coralDeep,
    this.icon,
    this.height = 76,
    this.fontSize = 28,
    this.outlined = false,
  });

  const BigButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 64,
    this.fontSize = 22,
  })  : color = Colors.white,
        edge = AppColors.blueDeep,
        outlined = true;

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const edgeH = 7.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: widget.height,
          margin: EdgeInsets.only(top: _down ? edgeH - 2 : 0, bottom: _down ? 2 : edgeH),
          decoration: BoxDecoration(
            color: enabled ? widget.color : AppColors.lockedGray,
            borderRadius: BorderRadius.circular(999),
            border: widget.outlined ? Border.all(color: AppColors.adventureBlue, width: 3) : null,
            boxShadow: _down || !enabled
                ? const []
                : [BoxShadow(color: widget.edge, offset: const Offset(0, edgeH))],
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: AppColors.navy, size: widget.fontSize + 6),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(widget.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(widget.fontSize)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon persegi bersudut 20, minimal 64 dp.
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color edge;
  const SquareIconButton(
      {super.key, required this.icon, required this.label, required this.onPressed, this.edge = AppColors.creamLine});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onPressed,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 5))],
                color: Colors.white,
              ),
              child: Icon(icon, color: AppColors.navy, size: 32),
            ),
          ),
        ),
      );
}

class StarCounter extends StatelessWidget {
  final int stars;
  const StarCounter({super.key, required this.stars});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 16, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [BoxShadow(color: AppColors.creamLine, offset: Offset(0, 4))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset(Assets.star, width: 40, height: 40),
          const SizedBox(width: 6),
          Text('$stars / 10', style: AppText.title(24)),
        ]),
      );
}

class ProgressPill extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const ProgressPill({super.key, required this.value, this.color = AppColors.forestGreen, this.height = 16});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            Container(color: const Color(0xFFE6EEF4)),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ]),
        ),
      );
}

class SpeechBubble extends StatelessWidget {
  final String text;
  final double fontSize;
  const SpeechBubble({super.key, required this.text, this.fontSize = 19});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.skyBlue, width: 3),
        ),
        child: Text(text, style: AppText.bodyText(fontSize)),
      );
}

/// Bingkai wajah karakter bulat.
class FaceBadge extends StatelessWidget {
  final String asset;
  final double size;
  const FaceBadge({super.key, required this.asset, this.size = 64});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.04),
        decoration: BoxDecoration(
          color: AppColors.cream,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [BoxShadow(color: Color(0x2234445D), offset: Offset(0, 4))],
        ),
        child: ClipOval(child: Image.asset(asset, fit: BoxFit.contain)),
      );
}

/// Kartu putih bersudut 28.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [BoxShadow(color: AppColors.creamLine, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

/// Header layar anak: tombol kembali, judul, dan widget kanan opsional.
class ScreenHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;
  const ScreenHeader({super.key, required this.title, required this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        child: Row(children: [
          SquareIconButton(icon: Icons.arrow_back_rounded, label: 'Kembali', onPressed: onBack),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppText.title(30), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (trailing != null) trailing!,
        ]),
      );
}
