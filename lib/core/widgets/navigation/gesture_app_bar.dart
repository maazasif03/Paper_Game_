import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class GestureAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GestureAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.center,
    this.trailing,
    this.horizontalPadding,
    this.height = 72.0,
  });

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? center;
  final Widget? trailing;
  final double? horizontalPadding;
  final double height;

  @override
  Widget build(BuildContext context) {
    final padding = horizontalPadding ?? AppTheme.spacing.xl;

    return SafeArea(
      bottom: false,
      child: Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: padding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) leading!,
            
            if (leading == null && title != null)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppTheme.text.caption.copyWith(
                          color: AppTheme.colors.accent,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      title!,
                      style: AppTheme.text.headingMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            
            if (center != null) ...[
              if (leading != null || title != null) const Spacer(),
              center!,
              if (trailing != null) const Spacer(),
            ] else if (leading != null && trailing != null) ...[
              const Spacer(),
            ],

            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}
