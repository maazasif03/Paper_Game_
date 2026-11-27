import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../model/gesture_rule.dart';
import '../widgets/gesture_rule_row.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';

/// Phase 12 — How To Play bottom sheet.
///
/// Displayed via [showHowToPlaySheet] (or raw [showModalBottomSheet]).
/// Fully instructional — NO game logic, NO camera, NO MediaPipe.
///
/// Figma Prompt 7 implementation.
class HowToPlayBottomSheet extends StatefulWidget {
  const HowToPlayBottomSheet({super.key});

  @override
  State<HowToPlayBottomSheet> createState() => _HowToPlayBottomSheetState();
}

class _HowToPlayBottomSheetState extends State<HowToPlayBottomSheet>
    with SingleTickerProviderStateMixin {
  // ── Stagger animation controller ──────────────────────────────────────────
  // Drives the entrance of each gesture-rule row.
  // Rows delay: Rock 80 ms | Paper 150 ms | Scissors 220 ms (Figma §11).
  late final AnimationController _staggerController;

  // One animation per gesture row — each carved out of [_staggerController]
  // using Interval so the controller runs a single timeline.
  late final List<Animation<double>> _rowAnimations;

  @override
  void initState() {
    super.initState();

    // Total timeline: last row starts at 220 ms and lasts 400 ms → 620 ms
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );

    const totalMs = 620.0;
    const rowDurationMs = 400.0;

    final delays = [80.0, 150.0, 220.0]; // Figma §11

    _rowAnimations = delays.map((delayMs) {
      final start = delayMs / totalMs;
      final end = (delayMs + rowDurationMs) / totalMs;
      return CurvedAnimation(
        parent: _staggerController,
        curve: Interval(start, end.clamp(0.0, 1.0), curve: Curves.easeOutCubic),
      );
    }).toList();

    _staggerController.forward();
  }

  @override
  void dispose() {
    _staggerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      // ── Sheet container (Figma §6) ─────────────────────────────────────
      decoration: BoxDecoration(
        color: const Color(0xFF0B1122),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        border: Border(
          top: BorderSide(color: const Color(0x12FFFFFF), width: 1),   // white 7%
          left: BorderSide(color: const Color(0x12FFFFFF), width: 1),
          right: BorderSide(color: const Color(0x12FFFFFF), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // On tablets, centre the content with a max width so the sheet
              // doesn't stretch to a very wide panel.
              final maxContentWidth =
                  constraints.maxWidth >= 600 ? 520.0 : double.infinity;
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Drag handle (Figma §8) ──────────────────────────
                        const SizedBox(height: 12),
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Title (Figma §9) ────────────────────────────────
                        Text(
                          'HOW TO PLAY',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.orbitron(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 13 * 0.14,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ── Gesture rows (Figma §10–14) ─────────────────────
                        Column(
                          children: List.generate(kGestureRules.length, (i) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: i < kGestureRules.length - 1 ? 12 : 0,
                              ),
                              child: GestureRuleRow(
                                rule: kGestureRules[i],
                                animation: _rowAnimations[i],
                              ),
                            );
                          }),
                        ),

                        // ── Info box (Figma §17) ────────────────────────────
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 18,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x147C3AED),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0x337C3AED),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Hold your gesture steady for 2 seconds so the AI can detect it',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.exo2(
                              fontSize: 12,
                              color: const Color(0xFFA78BFA),
                              height: 1.6,
                            ),
                          ),
                        ),

                        // ── "Got it!" button (Figma §18) ───────────────────
                        const SizedBox(height: 16),
                        Semantics(
                          label: 'Got it, close how to play',
                          child: SecondaryButton(
                            label: 'Got it!',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Public helper ──────────────────────────────────────────────────────────────

/// Shows the [HowToPlayBottomSheet] with the Figma-specified scrim and blur.
///
/// Usage from HomeScreen:
/// ```dart
/// showHowToPlaySheet(context);
/// ```
void showHowToPlaySheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    // ── Scrim: black 72% (Figma §5) ──────────────────────────────────────
    barrierColor: Colors.black.withValues(alpha: 0.72),
    // Allow dismiss by tapping outside (Figma §4)
    isDismissible: true,
    enableDrag: true,
    // isScrollControlled: true lets the sheet respect its own intrinsic
    // height and is required when content can be taller than half the screen.
    isScrollControlled: true,
    // Transparent so our Container decoration is fully visible.
    backgroundColor: Colors.transparent,
    // Backdrop blur sigma 8 (Figma §5)
    builder: (sheetContext) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: const HowToPlayBottomSheet(),
      );
    },
  );
}
