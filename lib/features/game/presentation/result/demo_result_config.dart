/// Phase 11 — Presentation-only result data model.
///
/// This is NOT a production game result. It carries no calculation logic,
/// no winner determination, no AI move generation.
/// Phase 17 (Game Engine) will supply real result data.
/// Phase 18 (Riverpod Integration) will wire it through production providers.
library;

import 'package:flutter/material.dart';
import '../../model/gesture_result.dart';
import '../../model/round_result.dart';

// ── Demo result type ──────────────────────────────────────────────────────────

/// Visual result state for the Result Overlay UI demo.
/// Values only drive which visual theme + copy to render.
enum DemoResultType {
  win,
  lose,
  draw,
}

// ── Demo gesture ──────────────────────────────────────────────────────────────

/// Presentation-only gesture values.
/// No Rock/Paper/Scissors comparison logic exists here.
enum DemoGesture {
  rock,
  paper,
  scissors,
}

extension DemoGestureExt on DemoGesture {
  String get emoji {
    switch (this) {
      case DemoGesture.rock:     return '✊';
      case DemoGesture.paper:    return '🖐️';
      case DemoGesture.scissors: return '✌️';
    }
  }

  String get displayName {
    switch (this) {
      case DemoGesture.rock:     return 'Rock';
      case DemoGesture.paper:    return 'Paper';
      case DemoGesture.scissors: return 'Scissors';
    }
  }
}

// ── Result visual config ──────────────────────────────────────────────────────

/// Carries all presentation values needed to render the Result Overlay.
/// Immutable. Constructed from [DemoResultType] via [DemoResultConfig.fromType].
///
/// Contract:
///   ResultOverlay receives a [DemoResultConfig] and renders UI.
///   It does NOT derive any of these values from game logic.
///   Phase 17 will later supply equivalent real values.
class DemoResultConfig {
  const DemoResultConfig({
    required this.resultType,
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.resultColor,
    required this.glowColor,
    required this.borderColor,
    required this.backgroundGradient,
    required this.playerGesture,
    required this.aiGesture,
  });

  final DemoResultType resultType;
  final String emoji;
  final String label;
  final String subtitle;
  final Color resultColor;
  final Color glowColor;
  final Color borderColor;
  final LinearGradient backgroundGradient;
  final DemoGesture playerGesture;
  final DemoGesture aiGesture;

  /// Fixed presentation data per Figma Prompt 6.
  /// Spec §24: WIN: You–Rock / AI–Scissors, LOSE: You–Rock / AI–Paper,
  /// DRAW: You–Rock / AI–Rock.
  factory DemoResultConfig.fromType(DemoResultType type) {
    switch (type) {
      case DemoResultType.win:
        return const DemoResultConfig(
          resultType: DemoResultType.win,
          emoji: '🏆',
          label: 'YOU WIN!',
          subtitle: 'Excellent! Your gesture beat the AI.',
          resultColor:  Color(0xFF22C55E),
          glowColor:    Color(0x6622C55E), // 40%
          borderColor:  Color(0x4D22C55E), // 30%
          backgroundGradient: LinearGradient(
            colors: [Color(0xFF0D1A12), Color(0xFF0A1F10)],
            begin: Alignment(-0.5, -1.0),
            end:   Alignment(0.5,   1.0),
          ),
          playerGesture: DemoGesture.rock,
          aiGesture:     DemoGesture.scissors,
        );

      case DemoResultType.lose:
        return const DemoResultConfig(
          resultType: DemoResultType.lose,
          emoji: '💀',
          label: 'AI WINS',
          subtitle: 'The AI predicted your move this time.',
          resultColor:  Color(0xFFF87171),
          glowColor:    Color(0x59EF4444), // 35%
          borderColor:  Color(0x4DEF4444), // 30%
          backgroundGradient: LinearGradient(
            colors: [Color(0xFF1A0D0D), Color(0xFF1F0A0A)],
            begin: Alignment(-0.5, -1.0),
            end:   Alignment(0.5,   1.0),
          ),
          playerGesture: DemoGesture.rock,
          aiGesture:     DemoGesture.paper,
        );

      case DemoResultType.draw:
        return const DemoResultConfig(
          resultType: DemoResultType.draw,
          emoji: '🤝',
          label: 'DRAW!',
          subtitle: 'Great minds think alike.',
          resultColor:  Color(0xFFFBBF24),
          glowColor:    Color(0x66F59E0B), // 40%
          borderColor:  Color(0x4DF59E0B), // 30%
          backgroundGradient: LinearGradient(
            colors: [Color(0xFF1A180D), Color(0xFF1F1A0A)],
            begin: Alignment(-0.5, -1.0),
            end:   Alignment(0.5,   1.0),
          ),
          playerGesture: DemoGesture.rock,
          aiGesture:     DemoGesture.rock,
        );
    }
  }

  /// Phase 17 — Constructs presentation config from calculated [RoundResult].
  ///
  /// Uses existing outcome styling (colors, gradient, labels, animations)
  /// and updates player and AI moves with the actual gestures played.
  factory DemoResultConfig.fromRoundResult(RoundResult result) {
    final base = DemoResultConfig.fromType(result.outcome.toDemoResultType());
    return DemoResultConfig(
      resultType: base.resultType,
      emoji: base.emoji,
      label: base.label,
      subtitle: base.subtitle,
      resultColor: base.resultColor,
      glowColor: base.glowColor,
      borderColor: base.borderColor,
      backgroundGradient: base.backgroundGradient,
      playerGesture: result.playerGesture.toDemoGesture(),
      aiGesture: result.computerGesture.toDemoGesture(),
    );
  }
}

// ── Phase 17 domain to presentation mappings ──────────────────────────────────

extension GestureTypeToDemo on GestureType {
  DemoGesture toDemoGesture() {
    switch (this) {
      case GestureType.rock:
        return DemoGesture.rock;
      case GestureType.paper:
        return DemoGesture.paper;
      case GestureType.scissors:
        return DemoGesture.scissors;
      case GestureType.unknown:
        return DemoGesture.rock;
    }
  }
}

extension RoundOutcomeToDemo on RoundOutcome {
  DemoResultType toDemoResultType() {
    switch (this) {
      case RoundOutcome.win:
        return DemoResultType.win;
      case RoundOutcome.lose:
        return DemoResultType.lose;
      case RoundOutcome.draw:
        return DemoResultType.draw;
    }
  }
}
