import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class LogoWidget extends StatelessWidget {
  const LogoWidget({
    super.key,
    this.size = 64.0,
    this.iconSize = 32.0,
    this.borderRadius,
    this.isAnimated = false,
  });

  final double size;
  final double iconSize;
  final double? borderRadius;
  final bool isAnimated;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppTheme.radii.cardRadius;
    
    Widget logo = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppTheme.gradients.primary, 
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          AppTheme.shadows.primaryGlow,
        ],
      ),
      child: Center(
        child: Icon(
          Icons.flash_on_rounded, 
          color: Colors.white,
          size: iconSize,
        ),
      ),
    );

    if (isAnimated) {
      // In phase 4, we keep animations lightweight. A subtle pulse can be added.
      // But for this presentational logo, we will keep it simple.
    }

    return logo;
  }
}
