import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class _Particle {
  _Particle({
    required this.xAlignment,
    required this.yStartFactor,
    required this.size,
    required this.durationMs,
    required this.delayMs,
    required this.color,
  });
  final double xAlignment;
  final double yStartFactor;
  final double size;
  final int durationMs;
  final int delayMs;
  final Color color;
}

class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({
    super.key,
    this.particleCount = 16,
    this.showParticles = true,
    this.showOrbs = true,
    this.animate = true,
  });

  final int particleCount;
  final bool showParticles;
  final bool showOrbs;
  final bool animate;

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with TickerProviderStateMixin {
  late AnimationController _bgController;
  late AnimationController _orb1Controller;
  late AnimationController _orb2Controller;
  late AnimationController _orb3Controller;
  late AnimationController _particlesController;

  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();

    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _orb1Controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    
    _orb2Controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 11),
    );
    
    _orb3Controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    _particlesController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );

    _generateParticles();
    _handleAnimationState();
  }

  @override
  void didUpdateWidget(covariant AnimatedBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _handleAnimationState();
    }
    if (oldWidget.particleCount != widget.particleCount) {
      _generateParticles();
    }
  }

  void _handleAnimationState() {
    if (widget.animate) {
      _bgController.repeat();
      _orb1Controller.repeat();
      _orb2Controller.repeat();
      _orb3Controller.repeat();
      _particlesController.repeat();
    } else {
      _bgController.stop();
      _orb1Controller.stop();
      _orb2Controller.stop();
      _orb3Controller.stop();
      _particlesController.stop();
    }
  }

  void _generateParticles() {
    final random = math.Random(42);
    _particles = List.generate(widget.particleCount, (index) {
      final isCyan = index % 2 == 0;
      return _Particle(
        xAlignment: -0.9 + (random.nextDouble() * 1.8),
        yStartFactor: random.nextDouble(),
        size: 1.5 + random.nextDouble() * 2.5,
        durationMs: 5000 + random.nextInt(6000),
        delayMs: random.nextInt(5000),
        color: isCyan ? AppTheme.colors.accent : AppTheme.colors.primary,
      );
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    _orb1Controller.dispose();
    _orb2Controller.dispose();
    _orb3Controller.dispose();
    _particlesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildAnimatedGradient(),
            if (widget.showOrbs) _buildOrbs(),
            if (widget.showParticles) _buildParticles(),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedGradient() {
    final color2Tween = ColorTween(
      begin: const Color(0xFF0D0626),
      end: const Color(0xFF0A0420),
    );

    final color3Tween = ColorTween(
      begin: const Color(0xFF050E1F),
      end: const Color(0xFF050B1A),
    );

    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        final progress = (math.sin(_bgController.value * math.pi * 2) + 1) / 2;
        final scale = 1.0 + (progress * 0.02);

        return Transform.scale(
          scale: scale,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.5, 1.0],
                colors: [
                  const Color(0xFF050915),
                  color2Tween.transform(progress) ?? const Color(0xFF0D0626),
                  color3Tween.transform(progress) ?? const Color(0xFF050E1F),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrbs() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Stack(
          children: [
            _OrbWidget(
              controller: _orb1Controller,
              color: AppTheme.colors.primary.withAlpha(71),
              size: 340,
              sigma: 45,
              initialX: -60,
              initialY: -50,
              ampX: 18,
              ampY: 14,
            ),
            _OrbWidget(
              controller: _orb2Controller,
              color: AppTheme.colors.blue.withAlpha(56),
              size: 300,
              sigma: 50,
              initialX: width > 0 ? (width - 250) : 100,
              initialY: height * 0.35,
              ampX: 20,
              ampY: 16,
            ),
            _OrbWidget(
              controller: _orb3Controller,
              color: AppTheme.colors.accent.withAlpha(56),
              size: 260,
              sigma: 40,
              initialX: width * 0.18,
              initialY: height > 0 ? (height - 230) : 600,
              ampX: 12,
              ampY: 10,
            ),
          ],
        );
      },
    );
  }

  Widget _buildParticles() {
    return AnimatedBuilder(
      animation: _particlesController,
      builder: (context, _) {
        final now = (_particlesController.value * 24000).toInt();
        return CustomPaint(
          size: Size.infinite,
          painter: _ParticlePainter(_particles, now),
        );
      },
    );
  }
}

class _OrbWidget extends StatelessWidget {
  const _OrbWidget({
    required this.controller,
    required this.color,
    required this.size,
    required this.sigma,
    required this.initialX,
    required this.initialY,
    required this.ampX,
    required this.ampY,
  });

  final AnimationController controller;
  final Color color;
  final double size;
  final double sigma;
  final double initialX;
  final double initialY;
  final double ampX;
  final double ampY;

  @override
  Widget build(BuildContext context) {
    final orb = ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withAlpha(0),
            ],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = controller.value;
        final dx = math.sin(progress * 2 * math.pi) * ampX;
        final dy = math.cos(progress * 2 * math.pi) * ampY;

        return Positioned(
          left: initialX + dx,
          top: initialY + dy,
          child: child!,
        );
      },
      child: orb,
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.particles, this.progressMs);

  final List<_Particle> particles;
  final int progressMs;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final elapsed = math.max(0, progressMs - p.delayMs);
      final localProgress = (elapsed % p.durationMs) / p.durationMs;

      final yOffset = math.sin(localProgress * math.pi) * -70.0;
      final opacity = math.max(0.0, math.sin(localProgress * math.pi) * 0.7);

      if (opacity <= 0) continue;

      final dx = (p.xAlignment + 1.0) / 2.0 * size.width;
      final dy = p.yStartFactor * size.height + yOffset;
      final offset = Offset(dx, dy);

      final paint = Paint()
        ..color = p.color.withAlpha((opacity * 255).round())
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 3);

      canvas.drawCircle(offset, p.size, paint);

      final corePaint = Paint()..color = p.color.withAlpha((opacity * 255).round());
      canvas.drawCircle(offset, p.size * 0.6, corePaint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => progressMs != oldDelegate.progressMs;
}
