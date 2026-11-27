import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../game_ui_phase.dart';

/// Visual camera viewport placeholder — NO real camera, NO CameraController,
/// NO camera permission. Phase 14 replaces this with the real camera preview.
class GameCameraPlaceholder extends StatefulWidget {
  const GameCameraPlaceholder({
    super.key,
    required this.phase,
    required this.countdownValue,
  });

  final GameUiPhase phase;
  final int countdownValue;

  @override
  State<GameCameraPlaceholder> createState() => _GameCameraPlaceholderState();
}

class _GameCameraPlaceholderState extends State<GameCameraPlaceholder>
    with TickerProviderStateMixin {
  // Border glow alternation (2s loop, only when not idle)
  late AnimationController _glowController;
  // Corner brackets pulse (1.2s loop, only when detecting)
  late AnimationController _bracketController;
  // Scan line (2.4s loop, only when detecting)
  late AnimationController _scanController;
  // Idle camera emoji pulse (2.5s loop)
  late AnimationController _idlePulseController;
  // Detecting rings + hand scale (0.8s loop)
  late AnimationController _detectingController;
  // Countdown number switcher + glow ring
  late AnimationController _countdownController;
  // GO entrance + pulse
  late AnimationController _goController;
  // Thinking spinner (1.4s loop)
  late AnimationController _thinkingController;
  // Thinking inner disc + dots (1.2s loop)
  late AnimationController _thinkingInnerController;
  // Revealed pulse (1.2s loop)
  late AnimationController _revealedController;
  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _bracketController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _scanController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
    _idlePulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500))..repeat(reverse: true);
    _detectingController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    _countdownController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _goController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _thinkingController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
    _thinkingInnerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _revealedController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _onPhaseChanged();
  }

  @override
  void didUpdateWidget(GameCameraPlaceholder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) {
      _onPhaseChanged();
    }
    if (widget.phase == GameUiPhase.countdown &&
        oldWidget.countdownValue != widget.countdownValue) {
      _countdownController.forward(from: 0);
    }
  }

  void _onPhaseChanged() {
    if (widget.phase == GameUiPhase.go) {
      _goController.forward(from: 0);
    }
    if (widget.phase == GameUiPhase.countdown) {
      _countdownController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _bracketController.dispose();
    _scanController.dispose();
    _idlePulseController.dispose();
    _detectingController.dispose();
    _countdownController.dispose();
    _goController.dispose();
    _thinkingController.dispose();
    _thinkingInnerController.dispose();
    _revealedController.dispose();
    super.dispose();
  }

  // ── Border glow color ─────────────────────────────────────────────────────

  List<BoxShadow> _buildBorderGlow() {
    if (widget.phase == GameUiPhase.idle) {
      return [BoxShadow(color: const Color(0x4D7C3AED), blurRadius: 6, spreadRadius: 0)];
    }
    final t = _glowController.value;
    final blurA = lerpDouble(14, 28, t)!;
    final blurB = lerpDouble(2, 6, t)!;
    final colorA = Color.lerp(const Color(0x667C3AED), const Color(0x8006B6D4), t)!;
    return [BoxShadow(color: colorA, blurRadius: blurA, spreadRadius: blurB)];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Clamp aspect ratio on landscape / very wide screens so the
          // placeholder doesn't become absurdly tall or short.
          final isLandscape = constraints.maxWidth > constraints.maxHeight;
          final ratio = isLandscape ? (4 / 3) : (3 / 4);
          return AspectRatio(
            aspectRatio: ratio,
            child: AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radii.cameraRadius),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF080E1E), Color(0xFF0D1428)],
                      begin: Alignment(-0.5, -1.0),
                      end: Alignment(0.5, 1.0),
                    ),
                    border: Border.all(color: const Color(0x4D7C3AED)),
                    boxShadow: _buildBorderGlow(),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radii.cameraRadius - 1),
                    child: child,
                  ),
                );
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Grid overlay (always visible)
                  CustomPaint(painter: _GridPainter()),
                  // Scan line (only during detecting)
                  if (widget.phase == GameUiPhase.detecting)
                    _buildScanLine(),
                  // Center content
                  Center(child: _buildCenterContent()),
                  // Corner brackets (always visible)
                  _buildCornerBrackets(),
                  // Status indicator bar (bottom)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: _buildStatusBar(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Scan line ────────────────────────────────────────────────────────────────

  Widget _buildScanLine() {
    return AnimatedBuilder(
      animation: _scanController,
      builder: (context, _) {
        final t = _scanController.value;
        final frac = t < 0.5
            ? lerpDouble(0.08, 0.90, t * 2)!
            : lerpDouble(0.90, 0.08, (t - 0.5) * 2)!;
        // Align: -1 = top, +1 = bottom
        final alignY = frac * 2.0 - 1.0;
        return Align(
          alignment: Alignment(0, alignY),
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [
                Colors.transparent,
                Color(0xFF06B6D4),
                Color(0xFF7C3AED),
                Color(0xFF06B6D4),
                Colors.transparent,
              ]),
              boxShadow: [
                BoxShadow(color: const Color(0xE506B6D4), blurRadius: 18),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Corner brackets ──────────────────────────────────────────────────────────

  Widget _buildCornerBrackets() {
    final isDetecting = widget.phase == GameUiPhase.detecting;
    return AnimatedBuilder(
      animation: _bracketController,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: List.generate(4, (index) {
            final delay = index * 0.15; // stagger 150ms / 1.2s total
            final t = (((_bracketController.value) - delay / 1.2 + 1.0) % 1.0);
            final opacity = isDetecting ? lerpDouble(0.6, 1.0, t)! : 0.7;
            final scale = isDetecting ? lerpDouble(1.0, 1.06, t)! : 1.0;
            final corners = [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ];
            return Align(
              alignment: corners[index],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: _CornerBracket(
                      corner: _CornerPosition.values[index],
                      isActive: isDetecting,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  // ── Status indicator bar ─────────────────────────────────────────────────────

  Widget _buildStatusBar() {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xCC050915), // 80% opacity
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0x12FFFFFF)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusDot(phase: widget.phase),
                const SizedBox(width: 8),
                Text(
                  _statusText,
                  style: AppTheme.text.caption.copyWith(
                    fontSize: 11,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _statusText {
    switch (widget.phase) {
      case GameUiPhase.idle:      return 'Point camera at hand';
      case GameUiPhase.detecting: return 'AI Detecting...';
      case GameUiPhase.countdown:
      case GameUiPhase.go:        return 'Round starting...';
      case GameUiPhase.thinking:  return 'AI choosing move...';
      case GameUiPhase.revealed:  return 'Gesture captured!';
    }
  }

  // ── Center content switcher ──────────────────────────────────────────────────

  Widget _buildCenterContent() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeOut,
      child: KeyedSubtree(
        key: ValueKey(_contentKey),
        child: _contentForPhase(),
      ),
    );
  }

  String get _contentKey {
    if (widget.phase == GameUiPhase.countdown) {
      return 'countdown_${widget.countdownValue}';
    }
    return widget.phase.name;
  }

  Widget _contentForPhase() {
    switch (widget.phase) {
      case GameUiPhase.idle:      return _buildIdleContent();
      case GameUiPhase.detecting: return _buildDetectingContent();
      case GameUiPhase.countdown: return _buildCountdownContent();
      case GameUiPhase.go:        return _buildGoContent();
      case GameUiPhase.thinking:  return _buildThinkingContent();
      case GameUiPhase.revealed:  return _buildRevealedContent();
    }
  }

  // STATE 1 — IDLE ─────────────────────────────────────────────────────────────

  Widget _buildIdleContent() {
    return AnimatedBuilder(
      animation: _idlePulseController,
      builder: (context, _) {
        final opacity = lerpDouble(0.5, 1.0, _idlePulseController.value)!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: opacity,
              child: const Text('📷', style: TextStyle(fontSize: 52)),
            ),
            const SizedBox(height: 10),
            Text(
              'Tap start to begin',
              style: AppTheme.text.bodyMedium.copyWith(
                fontSize: 13,
                color: const Color(0xFF475569),
              ),
            ),
          ],
        );
      },
    );
  }

  // STATE 2 — DETECTING ────────────────────────────────────────────────────────

  Widget _buildDetectingContent() {
    return AnimatedBuilder(
      animation: _detectingController,
      builder: (context, _) {
        final handScale = lerpDouble(1.0, 1.1, _detectingController.value)!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Expanding rings (3 rings with staggered delays via thinkingController)
                  ...List.generate(3, (i) => _buildDetectingRing(i)),
                  // Hand emoji
                  Transform.scale(
                    scale: handScale,
                    child: const Text('🖐️', style: TextStyle(fontSize: 52)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Scanning for hand...',
              style: AppTheme.text.bodyMedium.copyWith(
                fontSize: 13,
                color: const Color(0xFF06B6D4),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetectingRing(int index) {
    final ringSize = 64.0 + index * 23.0; // 64, 87, 110
    final delay = index * 0.333;
    return AnimatedBuilder(
      animation: _thinkingController,
      builder: (context, _) {
        final t = ((_thinkingController.value - delay + 1.0) % 1.0);
        final maxScale = 1.8 + index * 0.4;
        final scale = lerpDouble(1.0, maxScale, t)!;
        final opacity = lerpDouble(0.5, 0.0, t)!;
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF06B6D4), width: 2),
              ),
            ),
          ),
        );
      },
    );
  }

  // STATE 3 — COUNTDOWN ────────────────────────────────────────────────────────

  Widget _buildCountdownContent() {
    final entranceScale = Tween<double>(begin: 1.8, end: 1.0).animate(
      CurvedAnimation(parent: _countdownController, curve: const Interval(0.0, 0.58, curve: Curves.easeOut)),
    );
    // Pulse after entrance: 1.0 → 1.08 → 0.96 → 1.0
    final pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 33),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.96), weight: 33),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.0), weight: 34),
    ]).animate(CurvedAnimation(parent: _countdownController, curve: const Interval(0.58, 1.0, curve: Curves.easeInOut)));

    // Glow ring: scale 1.0 → 2.5, opacity 1 → 0
    final ringScale = Tween<double>(begin: 1.0, end: 2.5).animate(
      CurvedAnimation(parent: _countdownController, curve: const Interval(0.0, 0.7, curve: Curves.easeOut)),
    );
    final ringOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _countdownController, curve: const Interval(0.0, 0.7, curve: Curves.easeOut)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Scale countdown number down on compact placeholder widths
        final numberFontSize = (constraints.maxWidth * 0.38).clamp(56.0, 96.0);

        return AnimatedBuilder(
          animation: _countdownController,
          builder: (context, _) {
            final combinedScale = _countdownController.value < 0.58
                ? entranceScale.value
                : pulseScale.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Glow ring
                    Transform.scale(
                      scale: ringScale.value,
                      child: Opacity(
                        opacity: ringOpacity.value,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF7C3AED), width: 2),
                            boxShadow: [BoxShadow(color: const Color(0x807C3AED), blurRadius: 20)],
                          ),
                        ),
                      ),
                    ),
                    // Number
                    Transform.scale(
                      scale: combinedScale,
                      child: ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
                        ).createShader(b),
                        child: Text(
                          '${widget.countdownValue}',
                          style: AppTheme.text.displayLarge.copyWith(
                            fontSize: numberFontSize,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: [Shadow(color: const Color(0x807C3AED), blurRadius: 20)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Hold your gesture!',
                  style: AppTheme.text.caption.copyWith(fontSize: 12),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // STATE 4 — GO ────────────────────────────────────────────────────────────────

  Widget _buildGoContent() {
    final entranceScale = Tween<double>(begin: 1.8, end: 1.0).animate(
      CurvedAnimation(parent: _goController, curve: const Interval(0.0, 0.6, curve: Curves.elasticOut)),
    );
    final pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.95), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.08), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _goController, curve: const Interval(0.6, 1.0, curve: Curves.easeInOut)));

    return LayoutBuilder(
      builder: (context, constraints) {
        // Clamp GO text on compact placeholder widths
        final goFontSize = (constraints.maxWidth * 0.30).clamp(44.0, 72.0);

        return AnimatedBuilder(
          animation: _goController,
          builder: (context, _) {
            final s = _goController.value < 0.6 ? entranceScale.value : pulseScale.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF22C55E), width: 2),
                        boxShadow: [BoxShadow(color: const Color(0x9922C55E), blurRadius: 28)],
                      ),
                    ),
                    Transform.scale(
                      scale: s,
                      child: ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [Color(0xFF22C55E), Color(0xFF06B6D4)],
                        ).createShader(b),
                        child: Text(
                          'GO',
                          style: AppTheme.text.displayLarge.copyWith(
                            fontSize: goFontSize,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: [Shadow(color: const Color(0x9922C55E), blurRadius: 28)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Show your gesture!',
                  style: AppTheme.text.caption.copyWith(fontSize: 12),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // STATE 5 — THINKING ─────────────────────────────────────────────────────────
  // Visual AI-thinking animation only — NO AI behind this.

  Widget _buildThinkingContent() {
    return AnimatedBuilder(
      animation: Listenable.merge([_thinkingController, _thinkingInnerController]),
      builder: (context, _) {
        final innerScale = lerpDouble(0.85, 1.05, _thinkingInnerController.value)!;
        final innerOpacity = lerpDouble(0.6, 1.0, _thinkingInnerController.value)!;
        final rotation = _thinkingController.value * 2 * math.pi;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                // Spinning arc
                Transform.rotate(
                  angle: rotation,
                  child: CustomPaint(
                    size: const Size(80, 80),
                    painter: _ArcPainter(),
                  ),
                ),
                // Inner disc
                Transform.scale(
                  scale: innerScale,
                  child: Opacity(
                    opacity: innerOpacity,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x267C3AED),
                        border: Border.all(color: const Color(0x4D7C3AED)),
                      ),
                      child: const Center(
                        child: Icon(Icons.psychology_rounded, size: 28, color: Color(0xFFA78BFA)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Three dots
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => _buildThinkingDot(i)),
            ),
            const SizedBox(height: 8),
            Text(
              'AI is thinking...',
              style: AppTheme.text.bodyMedium.copyWith(
                fontSize: 12,
                color: const Color(0xFFA78BFA),
                letterSpacing: 0.08 * 12,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildThinkingDot(int index) {
    final delay = index * 0.267; // 180ms / 700ms
    return AnimatedBuilder(
      animation: _thinkingController,
      builder: (context, _) {
        final t = ((_thinkingController.value * 1.4 / 0.7 - delay + 2.0) % 1.0);
        // y: 0 → -6 → 0
        final yOffset = math.sin(t * math.pi) * -6.0;
        // opacity: 0.3 → 1 → 0.3
        final opacity = lerpDouble(0.3, 1.0, math.sin(t * math.pi))!;
        return Padding(
          padding: EdgeInsets.only(right: index < 2 ? 6.0 : 0),
          child: Transform.translate(
            offset: Offset(0, yOffset),
            child: Opacity(
              opacity: opacity.clamp(0.3, 1.0),
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // STATE 6 — REVEALED ─────────────────────────────────────────────────────────
  // Fixed sample gesture ✊ ROCK — no result calculation, no winner.

  Widget _buildRevealedContent() {
    return AnimatedBuilder(
      animation: _revealedController,
      builder: (context, _) {
        final pulse = lerpDouble(1.0, 1.08, _revealedController.value)!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: pulse,
              child: Container(
                decoration: const BoxDecoration(
                  boxShadow: [BoxShadow(color: Color(0xB206B6D4), blurRadius: 18)],
                ),
                child: const Text('✊', style: TextStyle(fontSize: 64)),
              ),
            ),
            const SizedBox(height: 12),
            // ROCK LOCKED badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x1F06B6D4),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x4D06B6D4)),
              ),
              child: Text(
                'ROCK LOCKED',
                style: AppTheme.text.headingSmall.copyWith(
                  fontSize: 10,
                  color: const Color(0xFF67E8F9),
                  letterSpacing: 0.1 * 10,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ── Grid CustomPainter ────────────────────────────────────────────────────────

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x0A7C3AED) // 4% opacity
      ..strokeWidth = 1.0;
    const spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter _) => false;
}

// ── Arc CustomPainter (thinking spinner) ─────────────────────────────────────

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    const startAngle = -math.pi / 2;
    const sweepAngle = 270 * math.pi / 180; // 270°
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
      ).createShader(rect);
    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter _) => false;
}

// ── Corner bracket widget ─────────────────────────────────────────────────────

enum _CornerPosition { topLeft, topRight, bottomLeft, bottomRight }

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({required this.corner, this.isActive = false});

  final _CornerPosition corner;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 22),
      painter: _CornerBracketPainter(corner: corner, isActive: isActive),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  const _CornerBracketPainter({required this.corner, required this.isActive});

  final _CornerPosition corner;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isActive
          ? const Color(0xFF06B6D4)
          : const Color(0x8006B6D4)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (isActive) {
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    }

    final w = size.width;
    final h = size.height;

    switch (corner) {
      case _CornerPosition.topLeft:
        canvas.drawLine(Offset(0, h * 0.6), const Offset(0, 0), paint);
        canvas.drawLine(const Offset(0, 0), Offset(w * 0.6, 0), paint);
        break;
      case _CornerPosition.topRight:
        canvas.drawLine(Offset(w, h * 0.6), Offset(w, 0), paint);
        canvas.drawLine(Offset(w, 0), Offset(w * 0.4, 0), paint);
        break;
      case _CornerPosition.bottomLeft:
        canvas.drawLine(Offset(0, h * 0.4), Offset(0, h), paint);
        canvas.drawLine(Offset(0, h), Offset(w * 0.6, h), paint);
        break;
      case _CornerPosition.bottomRight:
        canvas.drawLine(Offset(w, h * 0.4), Offset(w, h), paint);
        canvas.drawLine(Offset(w, h), Offset(w * 0.4, h), paint);
        break;
    }
  }

  @override
  bool shouldRepaint(_CornerBracketPainter old) =>
      old.corner != corner || old.isActive != isActive;
}

// ── Status dot ────────────────────────────────────────────────────────────────

class _StatusDot extends StatefulWidget {
  const _StatusDot({required this.phase});
  final GameUiPhase phase;

  @override
  State<_StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<_StatusDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _dotColor {
    switch (widget.phase) {
      case GameUiPhase.idle:      return const Color(0xFF334155);
      case GameUiPhase.detecting: return const Color(0xFF06B6D4);
      case GameUiPhase.countdown:
      case GameUiPhase.go:        return const Color(0xFFF59E0B);
      case GameUiPhase.thinking:  return const Color(0xFFA78BFA);
      case GameUiPhase.revealed:  return const Color(0xFF22C55E);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _dotColor;
    final isActive = widget.phase != GameUiPhase.idle;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final opacity = isActive ? lerpDouble(0.4, 1.0, _ctrl.value)! : 1.0;
        return Opacity(
          opacity: opacity,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: isActive
                  ? [BoxShadow(color: color.withAlpha(178), blurRadius: 7)]
                  : null,
            ),
          ),
        );
      },
    );
  }
}
