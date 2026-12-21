import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Crisp circular avatar with soft ring and graceful fallback initials.
class AvatarImage extends StatelessWidget {
  const AvatarImage({
    super.key,
    required this.assetPath,
    required this.size,
    required this.fallbackLabel,
    this.borderColor,
    this.borderWidth = 0,
    this.backgroundColor = AppColors.primarySoft,
  });

  final String assetPath;
  final double size;
  final String fallbackLabel;
  final Color? borderColor;
  final double borderWidth;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final inner = ClipOval(
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          color: backgroundColor,
          alignment: Alignment.center,
          child: Text(
            fallbackLabel,
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );

    if (borderColor == null || borderWidth <= 0) {
      return inner;
    }

    return Container(
      width: size + borderWidth * 2,
      height: size + borderWidth * 2,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: borderColor,
      ),
      child: inner,
    );
  }
}
