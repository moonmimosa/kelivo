import 'package:flutter/material.dart';

class AppShadows {
  static List<BoxShadow> soft = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.05),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];
}

/// Shared desktop popover wash. Alpha is unchanged from the previous
/// per-popover literals (`surface` @ 0.28 dark / 0.56 light).
class AppOverlayColors {
  static const double desktopPopoverAlphaDark = 0.28;
  static const double desktopPopoverAlphaLight = 0.56;

  static Color desktopPopoverSurface(ColorScheme cs) {
    final isDark = cs.brightness == Brightness.dark;
    return cs.surface.withValues(
      alpha: isDark ? desktopPopoverAlphaDark : desktopPopoverAlphaLight,
    );
  }
}

class AppRadii {
  static const double compact = 8;
  static const double control = 12;
  static const double card = 14;
  static const double large = 18;
  static const double capsule = 28;
}

class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
}

/// Semantic typography roles backed by the active Material 3 theme.
class AppTypography {
  const AppTypography._();

  static TextStyle pageTitle(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge!;

  static TextStyle sectionTitle(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium!;

  static TextStyle rowTitle(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall!;

  static TextStyle body(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!;

  static TextStyle supporting(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!;

  static TextStyle label(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium!;

  static TextStyle caption(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall!;
}
