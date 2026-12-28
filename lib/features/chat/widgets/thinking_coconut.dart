import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../l10n/app_localizations.dart';

class ThinkingCoconut extends StatelessWidget {
  const ThinkingCoconut({
    super.key,
    required this.thinking,
    required this.onTap,
  });

  final bool thinking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final label = thinking
        ? labels.chatMessageWidgetThinking
        : labels.chatMessageWidgetDeepThinking;
    Widget art = const CustomPaint(
      size: Size(28, 26),
      painter: _CoconutPainter(),
    );
    if (thinking &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context)) {
      art = art
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .rotate(
            begin: -.021,
            end: .021,
            alignment: Alignment.bottomCenter,
            duration: const Duration(milliseconds: 740),
            curve: Curves.easeInOut,
          );
    }
    return Semantics(
      label: label,
      button: onTap != null,
      child: GestureDetector(
        key: const ValueKey('assistant-thinking-coconut'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(width: 38, height: 30, child: Center(child: art)),
      ),
    );
  }
}

class _CoconutPainter extends CustomPainter {
  const _CoconutPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final shell = Path()
      ..moveTo(2.5, 12)
      ..cubicTo(2.8, 28.8, 25.2, 28.8, 25.5, 12)
      ..close();
    canvas.drawPath(
      shell,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCF9261), Color(0xFF874E34), Color(0xFF603425)],
        ).createShader(const Rect.fromLTWH(2, 10, 24, 15)),
    );
    p
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x99F7C693);
    canvas.drawPath(
      Path()
        ..moveTo(6, 16)
        ..quadraticBezierTo(7, 19, 9, 20)
        ..moveTo(10, 17)
        ..quadraticBezierTo(11, 20, 12.5, 21.6)
        ..moveTo(21, 16)
        ..lineTo(19.8, 18.3),
      p,
    );
    p.style = PaintingStyle.fill;
    void oval(double w, double h, int color) => canvas.drawOval(
      Rect.fromCenter(center: const Offset(14, 12), width: w, height: h),
      p..color = Color(color),
    );
    oval(23, 9, 0xFF804E37);
    oval(21, 7, 0xFFFFF3D9);
    oval(15, 4, 0xFFEBC795);
    canvas.drawPath(
      Path()
        ..moveTo(10, 11)
        ..quadraticBezierTo(9, 4, 2, 5)
        ..quadraticBezierTo(3, 11, 10, 11),
      p..color = const Color(0xFF609879),
    );
    canvas.drawPath(
      Path()
        ..moveTo(10, 11)
        ..quadraticBezierTo(9, 5, 14, 4)
        ..quadraticBezierTo(15, 10, 10, 11),
      p..color = const Color(0xFF8DBC83),
    );
    p
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2
      ..color = const Color(0xFFDE796D);
    canvas.drawPath(
      Path()
        ..moveTo(16, 12)
        ..lineTo(19, 3)
        ..lineTo(24, 2),
      p,
    );
    canvas.drawLine(
      const Offset(17.1, 8.7),
      const Offset(17.6, 7.2),
      p..color = const Color(0xFFFFEDDA),
    );
  }

  @override
  bool shouldRepaint(_CoconutPainter oldDelegate) => false;
}
