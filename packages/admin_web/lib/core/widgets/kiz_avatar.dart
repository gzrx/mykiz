import 'package:flutter/material.dart';

import '../theme/kiz_theme.dart';

/// Circular avatar showing the user's initials in the brand style.
class KizAvatar extends StatelessWidget {
  const KizAvatar({
    super.key,
    required this.initials,
    this.size = 44,
    this.fontSize = 16,
  });

  final String initials;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: KizColors.primary.withValues(alpha: 0.25),
        shape: BoxShape.circle,
        border: Border.all(color: KizColors.cardBorder),
      ),
      child: Text(
        initials,
        style: KizFonts.display(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: KizColors.secondary,
        ),
      ),
    );
  }
}
