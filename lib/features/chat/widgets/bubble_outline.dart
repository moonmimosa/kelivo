import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The tip and the body share one contour, including the glass clip and border.
class BubbleOutline extends ShapeBorder {
  const BubbleOutline({
    required this.right,
    required this.position,
    required this.radius,
    this.side = BorderSide.none,
  });

  static const reach = 7.0;
  final bool right;
  final double position;
  final double radius;
  final BorderSide side;

  @override
  EdgeInsets get dimensions =>
      EdgeInsets.only(left: right ? 0 : reach, right: right ? reach : 0);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final w = rect.width;
    final h = rect.height;
    if (w <= reach || h <= 0) return Path()..addRect(rect);
    final r = math.min(radius, math.min((w - reach) / 2, h / 2));
    final half = math.min(7.0, h / 5);
    // Leave room for both curves even on a one-line pill.
    final corner = math.min(r, (h - half * 2) * .36);
    final mid = corner + half + (h - 2 * (corner + half)) * position;
    double x(double distance) =>
        right ? rect.right - distance : rect.left + distance;
    final y = rect.top;
    final bottom = rect.bottom;
    final center = y + mid;
    const k = .55228475;
    return Path()
      ..moveTo(x(reach + corner), y)
      ..lineTo(x(w - r), y)
      ..cubicTo(x(w - r + k * r), y, x(w), y + r - k * r, x(w), y + r)
      ..lineTo(x(w), bottom - r)
      ..cubicTo(
        x(w),
        bottom - r + k * r,
        x(w - r + k * r),
        bottom,
        x(w - r),
        bottom,
      )
      ..lineTo(x(reach + corner), bottom)
      ..cubicTo(
        x(reach + corner * (1 - k)),
        bottom,
        x(reach),
        bottom - corner * (1 - k),
        x(reach),
        bottom - corner,
      )
      ..lineTo(x(reach), center + half)
      ..cubicTo(
        x(reach),
        center + half * .46,
        x(3.3),
        center + half * .32,
        x(1),
        center + .9,
      )
      ..quadraticBezierTo(x(-.3), center, x(1), center - .9)
      ..cubicTo(
        x(3.3),
        center - half * .32,
        x(reach),
        center - half * .46,
        x(reach),
        center - half,
      )
      ..lineTo(x(reach), y + corner)
      ..cubicTo(
        x(reach),
        y + corner * (1 - k),
        x(reach + corner * (1 - k)),
        y,
        x(reach + corner),
        y,
      )
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    final path = getOuterPath(rect);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path,
      side.toPaint()
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = side.width * 2,
    );
    canvas.restore();
  }

  @override
  BubbleOutline scale(double t) => BubbleOutline(
    right: right,
    position: position,
    radius: radius * t,
    side: side.scale(t),
  );
}
