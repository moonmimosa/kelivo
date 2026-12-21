import 'package:flutter/material.dart';

/// Applies the user's app-wide text size on top of the platform text scale.
class AppTextScale extends StatelessWidget {
  const AppTextScale({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final textScale = mediaQuery.textScaler.scale(1) * scale;
    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: TextScaler.linear(textScale)),
      child: child,
    );
  }
}
