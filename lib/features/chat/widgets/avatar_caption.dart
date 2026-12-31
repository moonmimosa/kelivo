import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/animations/status_animation.dart';

class AvatarCaption extends StatelessWidget {
  const AvatarCaption({
    super.key,
    required this.avatar,
    required this.caption,
    this.enabled = true,
    this.maxCaptionWidth = 40,
    this.user = false,
    this.thinking = false,
    this.alwaysShow = false,
    this.onTap,
  });

  final Widget avatar;
  final String caption;
  final bool enabled;
  final double maxCaptionWidth;
  final bool user;
  final bool thinking;
  final bool alwaysShow;
  final VoidCallback? onTap;

  double get avatarTopInset =>
      enabled &&
          (alwaysShow || thinking || caption.trim().isNotEmpty || onTap != null)
      ? 17
      : 0;

  @override
  Widget build(BuildContext context) {
    final text = caption.trim();
    if (avatarTopInset == 0) {
      if (onTap == null) return avatar;
      final labels = AppLocalizations.of(context)!;
      return Semantics(
        label: labels.chatMessageWidgetDeepThinking,
        button: true,
        child: GestureDetector(onTap: onTap, child: avatar),
      );
    }

    final labels = AppLocalizations.of(context)!;
    final label = text.isEmpty ? '♡' : text;
    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(top: avatarTopInset),
          child: avatar,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 2,
          child: Align(
            alignment: Alignment.topCenter,
            child: Semantics(
              label: thinking ? labels.chatMessageWidgetThinking : label,
              hint: onTap == null ? null : labels.chatMessageWidgetDeepThinking,
              button: onTap != null,
              child: GestureDetector(
                key: ValueKey(
                  user ? 'user-avatar-caption' : 'assistant-avatar-caption',
                ),
                onTap: onTap,
                behavior: HitTestBehavior.opaque,
                child: CustomPaint(
                  painter: _AvatarCaptionPainter(tailOnRight: user),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxCaptionWidth - 6),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        3,
                        2,
                        3,
                        2 + _AvatarCaptionPainter.tailHeight,
                      ),
                      child: SizedBox(
                        height: 12,
                        child: Center(
                          widthFactor: 1,
                          child: thinking
                              ? const _ThinkingDots()
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ExcludeSemantics(
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        color: Color(0xFF64626A),
                                        fontSize: 9,
                                        height: 1.15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AvatarCaptionPainter extends CustomPainter {
  const _AvatarCaptionPainter({this.tailOnRight = false});

  static const tailHeight = 6.0;

  /// The speech-bubble notch sits near the leading edge of the label and
  /// leans toward the avatar below, mirroring to the right for user bubbles.
  static const _tailBaseInner = 5.0;
  static const _tailBaseOuter = 14.0;
  static const _tailTip = 2.5;

  final bool tailOnRight;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - tailHeight;
    double m(double x) => tailOnRight ? size.width - x : x;
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, bottom),
          const Radius.circular(7),
        ),
      );
    final tail = Path()
      ..moveTo(m(_tailBaseOuter), bottom)
      ..quadraticBezierTo(
        m((_tailBaseOuter + _tailTip) / 2),
        bottom + 3,
        m(_tailTip),
        size.height,
      )
      ..quadraticBezierTo(
        m(_tailTip + 2),
        bottom + 2,
        m(_tailBaseInner),
        bottom,
      )
      ..close();
    final outline = Path.combine(PathOperation.union, body, tail);
    canvas.drawShadow(outline, const Color(0x26000000), 2, true);
    canvas.drawPath(outline, Paint()..color = const Color(0xFAFFFFFF));
  }

  @override
  bool shouldRepaint(_AvatarCaptionPainter oldDelegate) =>
      tailOnRight != oldDelegate.tailOnRight;
}

class _ThinkingDots extends StatelessWidget {
  const _ThinkingDots();

  @override
  Widget build(BuildContext context) {
    return StatusAnimation(
      key: const ValueKey('avatar-thinking-dots'),
      duration: const Duration(milliseconds: 950),
      builder: (context, progress) => ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (context, value, dot) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2.5,
          children: [
            for (var index = 0; index < 3; index++)
              Transform.translate(
                offset: Offset(0, -2 * _bounce(value - index * .13)),
                child: dot,
              ),
          ],
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFA4A2AA),
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 3.5),
        ),
      ),
    );
  }

  double _bounce(double phase) {
    final position = (phase / .45).clamp(0.0, 1.0);
    return Curves.easeInOut.transform(1 - (2 * position - 1).abs());
  }
}
