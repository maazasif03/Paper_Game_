import 'package:flutter/material.dart';

/// Phase 12 — Instructional data model for a single gesture rule row.
///
/// This is STATIC DISPLAY DATA only. It carries no comparison logic,
/// no winner calculation, no AI inference.
/// It simply describes what to render in the How To Play bottom sheet.
class GestureRule {
  const GestureRule({
    required this.emoji,
    required this.name,
    required this.color,
    required this.beatsName,
  });

  final String emoji;
  final String name;
  final Color color;

  /// The name of the gesture this gesture beats — display text only.
  final String beatsName;
}

/// The three static gesture rules shown in the How To Play sheet.
/// Figma Prompt 7 §15 specifies exactly these values.
///
/// CONTRACT: These are instructional copy values.
/// DO NOT use for game-logic comparisons (Phase 17 owns that).
const List<GestureRule> kGestureRules = [
  GestureRule(
    emoji: '✊',
    name: 'Rock',
    color: Color(0xFFF87171),
    beatsName: 'Scissors',
  ),
  GestureRule(
    emoji: '🖐️',
    name: 'Paper',
    color: Color(0xFF60A5FA),
    beatsName: 'Rock',
  ),
  GestureRule(
    emoji: '✌️',
    name: 'Scissors',
    color: Color(0xFF4ADE80),
    beatsName: 'Paper',
  ),
];
