import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Phase 4 reusable MoveCard — updated in Phase 10 to match Figma spec.
/// Used in the Game Screen move comparison row.
/// Gesture changes use AnimatedSwitcher (driven from parent).
class MoveCard extends StatelessWidget {
  const MoveCard({
    super.key,
    required this.isAI,
    this.gestureName,
    this.gestureEmoji,
  });

  final bool isAI;
  final String? gestureName;
  final String? gestureEmoji;

  bool get _isRevealed => gestureEmoji != null;

  // AI card: purple→blue gradient. Player card: cyan→green gradient.
  LinearGradient get _gradient => isAI
      ? const LinearGradient(
          colors: [Color(0x2E7C3AED), Color(0x142563EB)], // 18% + 8%
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
      : const LinearGradient(
          colors: [Color(0x2E06B6D4), Color(0x1410B981)], // 18% + 8%
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );

  Color get _borderColor => isAI
      ? const Color(0x4D7C3AED) // purple 30%
      : const Color(0x4D06B6D4); // cyan 30%

  Color get _labelColor => isAI
      ? const Color(0xFFA78BFA)
      : const Color(0xFF67E8F9);

  BoxShadow? get _revealedGlow => _isRevealed
      ? BoxShadow(
          color: (isAI ? const Color(0x407C3AED) : const Color(0x4006B6D4)),
          blurRadius: 20,
        )
      : null;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(AppTheme.radii.cardRadius),
        border: Border.all(color: _borderColor),
        boxShadow: _revealedGlow != null ? [_revealedGlow!] : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Label: "AI Move" / "Your Move"
          Text(
            isAI ? 'AI Move' : 'Your Move',
            style: AppTheme.text.caption.copyWith(color: _labelColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          // Emoji: ❓ or gesture
          Text(
            _isRevealed ? gestureEmoji! : '❓',
            style: const TextStyle(fontSize: 38),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          // Gesture name
          Text(
            _isRevealed ? (gestureName ?? '') : '',
            style: AppTheme.text.bodySmall.copyWith(
              fontSize: 11,
              color: const Color(0xFF475569),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
