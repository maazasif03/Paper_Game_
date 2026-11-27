/// Phase 11 — Confetti particle system for WIN result.
///
/// Lightweight custom implementation using a single AnimationController
/// + CustomPaint. No third-party confetti dependency.
/// Only rendered for [DemoResultType.win].
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

// ── Confetti particle data ────────────────────────────────────────────────────

const _kParticleCount = 48;
const _kConfettiColors = [
  Color(0xFF7C3AED), // purple
  Color(0xFF06B6D4), // cyan
  Color(0xFF22C55E), // green
  Color(0xFFFBBF24), // amber
  Color(0xFFEC4899), // pink
  Color(0xFFF97316), // orange
];

class _ConfettiParticle {
  _ConfettiParticle({
    required this.angle,
    required this.distance,
    required this.size,
    required this.color,
    required this.delayFraction, // 0.0–1.0 mapped from 0–300ms over total duration
    required this.durationFraction, // 1.4–2.0 / maxDuration
    required this.isRect,
    required this.startRotation,
    required this.endRotation,
  });

  final double angle;       // radians
  final double distance;    // 60–180px
  final double size;        // 5–12px
  final Color color;
  final double delayFraction;
  final double durationFraction;
  final bool isRect;
  final double startRotation; // radians
  final double endRotation;   // radians
}

List<_ConfettiParticle> _generateParticles(int seed) {
  final rng = math.Random(seed);
  return List.generate(_kParticleCount, (i) {
    const maxDurationMs = 2000;
    const minDurationMs = 1400;
    final durationMs = minDurationMs + rng.nextInt(maxDurationMs - minDurationMs);
    final delayMs = rng.nextInt(300);

    return _ConfettiParticle(
      angle: rng.nextDouble() * 2 * math.pi,
      distance: 60.0 + rng.nextDouble() * 120.0,
      size: 5.0 + rng.nextDouble() * 7.0,
      color: _kConfettiColors[i % _kConfettiColors.length],
      delayFraction: delayMs / maxDurationMs,
      durationFraction: durationMs / maxDurationMs,
      isRect: rng.nextBool(),
      startRotation: (rng.nextDouble() - 0.5) * math.pi * 2,
      endRotation: (rng.nextDouble() - 0.5) * math.pi * 3, // –270° to +270°
    );
  });
}

// ── Confetti painter ──────────────────────────────────────────────────────────

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.particles,
    required this.progress, // 0.0 → 1.0, looped
  });

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.35);

    for (final p in particles) {
      // Adjust progress for this particle's delay + duration
      final localStart = p.delayFraction;
      final localEnd = localStart + p.durationFraction;
      if (progress < localStart || progress > localEnd) continue;

      final t = ((progress - localStart) / p.durationFraction).clamp(0.0, 1.0);

      // Cubic bezier approximation [0.2, 0.8, 0.6, 1.0]
      final easedT = _cubicBezierApprox(t);

      // Position: center → angle/distance
      final dx = math.cos(p.angle) * p.distance * easedT;
      final dy = math.sin(p.angle) * p.distance * easedT;
      final offset = center + Offset(dx, dy);

      // Scale: 0 → 1.2 → 0.8 → 0
      double scale;
      if (t < 0.25) {
        scale = (t / 0.25) * 1.2;
      } else if (t < 0.6) {
        scale = 1.2 - ((t - 0.25) / 0.35) * 0.4;
      } else {
        scale = 0.8 - ((t - 0.6) / 0.4) * 0.8;
      }

      // Opacity: 0 → 1 → 1 → 0
      double opacity;
      if (t < 0.1) {
        opacity = t / 0.1;
      } else if (t < 0.7) {
        opacity = 1.0;
      } else {
        opacity = 1.0 - ((t - 0.7) / 0.3);
      }

      if (scale <= 0 || opacity <= 0) continue;

      final paint = Paint()
        ..color = p.color.withAlpha((opacity.clamp(0.0, 1.0) * 255).round());

      final rotation = p.startRotation + (p.endRotation - p.startRotation) * t;
      final halfSize = (p.size * scale) / 2;

      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.rotate(rotation);

      if (p.isRect) {
        // Rounded rectangle
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: halfSize * 2,
          height: halfSize,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          paint,
        );
      } else {
        // Circle
        canvas.drawCircle(Offset.zero, halfSize, paint);
      }

      canvas.restore();
    }
  }

  /// Cubic bezier approximation for [0.2, 0.8, 0.6, 1.0]
  double _cubicBezierApprox(double t) {
    // Piecewise approximation
    if (t < 0.5) {
      return 2.4 * t * t;
    } else {
      return 1.0 - math.pow(1.0 - t, 2.5) * 0.6;
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

// ── Public widget ─────────────────────────────────────────────────────────────

/// Renders confetti for WIN result.
///
/// Uses a single [AnimationController] that loops continuously.
/// Call [dispose] via the parent's dispose chain — this widget owns
/// no controllers itself; the parent passes [animation].
///
/// The [Stack] parent must allow overflow for particles to exit the card.
class ResultConfetti extends StatefulWidget {
  const ResultConfetti({super.key});

  @override
  State<ResultConfetti> createState() => _ResultConfettiState();
}

class _ResultConfettiState extends State<ResultConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _generateParticles(42);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
          );
        },
      ),
    );
  }
}
