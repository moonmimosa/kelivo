import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/animations/status_animation.dart';

class AvatarCaption extends StatelessWidget {
  const AvatarCaption({
    super.key,
    required this.avatar,
    required this.caption,
    this.user = false,
    this.thinking = false,
    this.onTap,
  });

  final Widget avatar;
  final String caption;
  final bool user;
  final bool thinking;
  final VoidCallback? onTap;

  double get avatarTopInset =>
      thinking || caption.trim().isNotEmpty || onTap != null ? 14 : 0;

  @override
  Widget build(BuildContext context) {
    final text = caption.trim();
    if (avatarTopInset == 0) return avatar;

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
          top: 0,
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
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFAFFFFFF),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 5,
                        offset: Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
                    ),
                    child: SizedBox(
                      height: 13,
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
                                      fontSize: 10,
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
      ],
    );
  }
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
