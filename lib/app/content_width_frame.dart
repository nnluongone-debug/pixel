import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Keeps the whole app in a centered phone-width column on wide screens
/// (iPad), so the phone-first layouts keep their proportions. Narrow screens
/// pass through untouched.
class ContentWidthFrame extends StatelessWidget {
  const ContentWidthFrame({super.key, required this.child});

  static const double maxWidth = 600;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;

    final width = math.min(media.size.width, maxWidth);
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: SizedBox(
          width: width,
          // Widgets sizing from MediaQuery (sheets, dialogs) must see the column, not the window.
          child: MediaQuery(
            data: media.copyWith(size: Size(width, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
