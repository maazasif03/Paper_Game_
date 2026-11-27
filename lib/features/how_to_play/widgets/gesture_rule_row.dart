import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../model/gesture_rule.dart';
import '../../../../core/theme/app_theme.dart';

/// Phase 12 — Reusable instructional gesture rule row.
///
/// Renders one [GestureRule] in the How To Play bottom sheet.
/// Supports a subtle scale interaction on tap/hover (Figma Prompt 7 §13).
/// Animates in via [SlideTransition] + [FadeTransition] driven by the
/// parent's [AnimationController] through the [animation] parameter.
///
/// No game logic. No navigation. Display-only.
class GestureRuleRow extends StatefulWidget {
  const GestureRuleRow({
    super.key,
    required this.rule,
    required this.animation,
  });

  final GestureRule rule;

  /// Combined opacity+slide animation driven by the sheet's stagger controller.
  final Animation<double> animation;

  @override
  State<GestureRuleRow> createState() => _GestureRuleRowState();
}

class _GestureRuleRowState extends State<GestureRuleRow>
    with SingleTickerProviderStateMixin {
  // Interaction scale (hover / tap → 1.02)
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: AppTheme.animations.fast,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onEnter(_) => _scaleController.forward();
  void _onExit(_) => _scaleController.reverse();
  void _onTapDown(_) => _scaleController.forward();
  void _onTapUp(_) => _scaleController.reverse();
  void _onTapCancel() => _scaleController.reverse();

  @override
  Widget build(BuildContext context) {
    // Slide from x: -20 → 0 combined with opacity 0 → 1
    final slideAnimation = Tween<Offset>(
      begin: const Offset(-20 / 400, 0), // -20px normalised to a fraction
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: widget.animation, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: widget.animation,
      child: SlideTransition(
        position: slideAnimation,
        child: MouseRegion(
          onEnter: _onEnter,
          onExit: _onExit,
          child: GestureDetector(
            onTapDown: _onTapDown,
            onTapUp: _onTapUp,
            onTapCancel: _onTapCancel,
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) => Transform.scale(
                scale: _scaleAnimation.value,
                child: child,
              ),
              child: Semantics(
                // Accessible description: conveys full rule without relying on emoji alone.
                label: '${widget.rule.name} — beats ${widget.rule.beatsName}',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    // white 3.5% opacity background (Figma §12)
                    color: const Color(0x09FFFFFF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      // white 6% opacity border (Figma §12)
                      color: const Color(0x0FFFFFFF),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Emoji
                      Text(
                        widget.rule.emoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                      const SizedBox(width: 16),

                      // Gesture name + rule text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Gesture name — Exo2 14px bold, gesture colour
                            Text(
                              widget.rule.name,
                              style: GoogleFonts.exo2(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: widget.rule.color,
                              ),
                            ),
                            const SizedBox(height: 2),
                            // "Beats [OtherGesture]" — Exo2 12px muted
                            RichText(
                              text: TextSpan(
                                style: GoogleFonts.exo2(
                                  fontSize: 12,
                                  color: AppTheme.colors.textMuted,
                                ),
                                children: [
                                  const TextSpan(text: 'Beats '),
                                  TextSpan(
                                    text: widget.rule.beatsName,
                                    style: GoogleFonts.exo2(
                                      fontSize: 12,
                                      color: AppTheme.colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
