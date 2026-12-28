import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

class ThinkingPaws extends StatefulWidget {
  const ThinkingPaws({super.key, required this.thinking, this.onTap});

  final bool thinking;
  final VoidCallback? onTap;

  @override
  State<ThinkingPaws> createState() => _ThinkingPawsState();
}

class _ThinkingPawsState extends State<ThinkingPaws>
    with SingleTickerProviderStateMixin {
  late final AnimationController _steps = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );

  @override
  void didUpdateWidget(covariant ThinkingPaws oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.thinking != widget.thinking) _syncAnimation();
  }

  void _syncAnimation() {
    final animate =
        widget.thinking &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    if (animate) {
      if (!_steps.isAnimating) _steps.repeat();
    } else {
      _steps.stop();
      _steps.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void dispose() {
    _steps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final animate =
        widget.thinking &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    return Semantics(
      label: widget.thinking
          ? labels.chatMessageWidgetThinking
          : labels.chatMessageWidgetDeepThinking,
      button: widget.onTap != null,
      child: GestureDetector(
        key: const ValueKey('assistant-thinking-paws'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: 34,
          height: 27,
          child: animate
              ? AnimatedBuilder(
                  animation: _steps,
                  builder: (context, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Opacity(
                          opacity: _opacityForStep(_steps.value, i),
                          child: _print(color, i),
                        ),
                    ],
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 2; i++)
                      Opacity(opacity: .5, child: _print(color, i)),
                  ],
                ),
        ),
      ),
    );
  }

  double _opacityForStep(double progress, int index) {
    final phase = (progress - index / 3) % 1;
    if (phase < .17) return (phase / .17).clamp(0, 1);
    if (phase < .45) return 1;
    if (phase < .78) return (1 - (phase - .45) / .33).clamp(0, 1);
    return 0;
  }

  Widget _print(Color color, int index) => Transform.translate(
    offset: Offset(0, index.isEven ? 2 : -2),
    child: Transform.rotate(
      angle: index.isEven ? .48 : .82,
      child: SizedBox(
        width: 9,
        height: 13,
        child: CustomPaint(painter: _PawPrintPainter(color)),
      ),
    ),
  );
}

class _PawPrintPainter extends CustomPainter {
  const _PawPrintPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final scale = size.width / 10;
    canvas.save();
    canvas.scale(scale, scale);
    canvas.drawOval(const Rect.fromLTWH(2.2, 7.3, 5.8, 6.1), paint);
    canvas.drawOval(const Rect.fromLTWH(0.4, 3.7, 2.6, 3.7), paint);
    canvas.drawOval(const Rect.fromLTWH(3.3, 1.4, 2.7, 3.6), paint);
    canvas.drawOval(const Rect.fromLTWH(6.8, 3.8, 2.5, 3.6), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PawPrintPainter oldDelegate) =>
      oldDelegate.color != color;
}
