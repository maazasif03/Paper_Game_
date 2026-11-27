import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/background/animated_background.dart';
import '../../../core/widgets/branding/logo_widget.dart';
import '../../../core/widgets/buttons/primary_button.dart';
import '../../../core/widgets/buttons/secondary_button.dart';
import '../../../core/widgets/cards/stat_card.dart';
import '../../../services/storage/local_storage_service.dart';
import '../../how_to_play/view/how_to_play_bottom_sheet.dart';
import '../model/user_stats.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialStats});

  final UserStats? initialStats;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late AnimationController _ambientController;
  late AnimationController _heroGlowController;

  late Animation<double> _appBarOpacity;
  late Animation<Offset> _appBarOffset;

  late Animation<double> _heroOpacity;
  late Animation<double> _heroScale;

  late Animation<double> _actionsOpacity;
  late Animation<Offset> _actionsOffset;

  void _onStatsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialStats == null) {
      LocalStorageService.instance.init();
    }
    LocalStorageService.instance.statsNotifier.addListener(_onStatsChanged);
    
    // Entrance Animations
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // App Bar: 0ms -> 450ms
    _appBarOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.0, 0.45, curve: Curves.easeOut)),
    );
    _appBarOffset = Tween<Offset>(begin: const Offset(0, -18), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.0, 0.45, curve: Curves.easeOut)),
    );

    // Hero: 100ms -> 700ms (0.1 to 0.7)
    _heroOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.1, 0.7, curve: Curves.easeOut)),
    );
    _heroScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.1, 0.7, curve: Curves.easeOutBack)),
    );

    // Actions: 300ms -> 800ms (0.3 to 0.8)
    _actionsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.3, 0.8, curve: Curves.easeOut)),
    );
    _actionsOffset = Tween<Offset>(begin: const Offset(0, 30), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.3, 0.8, curve: Curves.easeOut)),
    );

    // Ambient animations
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12), // 12 is LCM of 2.5, 2.2, 3 so it's not exact but good enough for continuous
    )..repeat();

    _heroGlowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2), // 4 seconds total (forward + reverse)
    )..repeat(reverse: true);

    _entranceController.forward();
  }

  @override
  void dispose() {
    LocalStorageService.instance.statsNotifier.removeListener(_onStatsChanged);
    _entranceController.dispose();
    _ambientController.dispose();
    _heroGlowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && _entranceController.value == 0.0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entranceController.value = 1.0;
      });
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: AnimatedBackground(),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isShortScreen = constraints.maxHeight < 650;
                // On tablets, constrain content width for comfortable reading
                final isTabletWidth = constraints.maxWidth >= 600;
                final hPad = isTabletWidth ? 48.0 : 24.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        // Tablet: cap content width so it doesn't stretch full 800px
                        maxWidth: isTabletWidth ? 560.0 : double.infinity,
                      ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top gap: reduce on short/compact screens
                        SizedBox(height: isShortScreen ? 24.0 : 40.0),
                        _buildAppBar(),
                        const SizedBox(height: 8.0),

                        SizedBox(height: isShortScreen ? 16.0 : 32.0),

                        _buildHeroSection(),

                        SizedBox(height: isShortScreen ? 24.0 : 40.0),

                        _buildStatsSection(isShortScreen),

                        SizedBox(height: isShortScreen ? 32.0 : 40.0),

                        _buildBottomActions(),
                        // Bottom gap adapts to screen height
                        SizedBox(height: isShortScreen ? 32.0 : 48.0),
                      ],
                    ),
                    ),
                  ),
                );
              }
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        return Transform.translate(
          offset: _appBarOffset.value,
          child: Opacity(
            opacity: _appBarOpacity.value,
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ready to play?',
                style: AppTheme.text.bodyMedium.copyWith(
                  fontSize: 11,
                  color: const Color(0xFF475569),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'AI Battle',
                style: AppTheme.text.displaySmall.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, child) {
              final t = (_ambientController.value * 12 / 2.5) % 1.0;
              final cycle = math.sin(t * math.pi);

              final Color glowColor = Color.lerp(
                const Color(0xFF7C3AED), 
                const Color(0xFF06B6D4), 
                cycle,
              ) ?? const Color(0xFF7C3AED);
              
              final double blurRadius = 12.0 + (16.0 * cycle);

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: glowColor,
                      blurRadius: blurRadius,
                    ),
                  ],
                ),
                child: const LogoWidget(
                  size: 40,
                  iconSize: 18,
                  borderRadius: 12,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        return Transform.scale(
          scale: _heroScale.value,
          child: Opacity(
            opacity: _heroOpacity.value,
            child: child,
          ),
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _heroGlowController,
              builder: (context, child) {
                final scale = 1.0 + (0.18 * _heroGlowController.value);
                final opacity = 0.15 + (0.25 * _heroGlowController.value);
                return Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 160,
                height: 160,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x4D7C3AED),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildAnimatedGesture('✊', 0.0),
                    const SizedBox(width: 10),
                    _buildAnimatedGesture('🖐️', 0.35),
                    const SizedBox(width: 10),
                    _buildAnimatedGesture('✌️', 0.7),
                  ],
                ),
                const SizedBox(height: 16),
                
                Text(
                  'ROCK PAPER',
                  style: AppTheme.text.displayMedium.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                    color: Colors.white,
                  ),
                ),
                ShaderMask(
                  shaderCallback: (bounds) => AppTheme.gradients.primary.createShader(bounds),
                  child: Text(
                    'SCISSORS AI',
                    style: AppTheme.text.displayMedium.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                      color: Colors.white,
                    ),
                  ),
                ),
                
                const SizedBox(height: 6),
                
                Text(
                  'Show your hand. Beat the machine.',
                  style: AppTheme.text.bodyMedium.copyWith(
                    fontSize: 13,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
    );
  }

  Widget _buildAnimatedGesture(String emoji, double delaySeconds) {
    return AnimatedBuilder(
      animation: _ambientController,
      builder: (context, child) {
        final double t = ((_ambientController.value * 12 - delaySeconds) / 2.2) % 1.0;
        final floatY = math.sin(t * math.pi * 2) * 5.0 - 5.0;

        return Transform.translate(
          offset: Offset(0, floatY),
          child: Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x807C3AED),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 46),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatsSection(bool isShortScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedBuilder(
          animation: _entranceController,
          builder: (context, child) {
            final opacity = Curves.easeOut.transform((_entranceController.value - 0.2).clamp(0.0, 0.3) / 0.3);
            final offset = (1.0 - opacity) * 18.0;
            return Transform.translate(
              offset: Offset(0, offset),
              child: Opacity(opacity: opacity, child: child),
            );
          },
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) {
                  final double t = ((_ambientController.value * 12 - 1.0).clamp(0.0, 12.0) / 3.0) % 1.0;
                  final double rotation = math.sin(t * math.pi * 2) * (15 * math.pi / 180);
                  return Transform.rotate(
                    angle: rotation,
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      size: 14,
                      color: Color(0xFFFBBF24),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              Text(
                'YOUR STATS',
                style: AppTheme.text.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                  letterSpacing: 11 * 0.06,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        
        LayoutBuilder(
          builder: (context, constraints) {
            final stats = widget.initialStats ?? LocalStorageService.instance.currentStats;
            final played = stats.played.toDouble();
            final wins = stats.wins.toDouble();
            final losses = stats.losses.toDouble();
            final draws = stats.draws.toDouble();

            final isNarrow = constraints.maxWidth < 340;
            if (isNarrow) {
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _buildStatCard('Played', played, 0, false)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildStatCard('Wins', wins, 1, false)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildStatCard('Losses', losses, 2, false)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildStatCard('Draws', draws, 3, false)),
                    ],
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: _buildStatCard('Played', played, 0, false)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Wins', wins, 1, false)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Losses', losses, 2, false)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Draws', draws, 3, false)),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, double targetValue, int index, bool isPercentage) {
    final double startTime = 0.2 + (index * 0.08);
    final double endTime = startTime + 0.45;

    final opacityTween = Tween<double>(begin: 0.0, end: 1.0);
    final offsetTween = Tween<Offset>(begin: const Offset(0, 18), end: Offset.zero);

    Color valueColor;
    switch (label) {
      case 'Wins':
        valueColor = const Color(0xFF22C55E);
        break;
      case 'Losses':
        valueColor = const Color(0xFFF87171);
        break;
      case 'Draws':
      case 'Draw':
        valueColor = const Color(0xFFFBBF24);
        break;
      default:
        valueColor = const Color(0xFFE2E8F0);
    }

    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        final curve = CurvedAnimation(
          parent: _entranceController,
          curve: Interval(startTime.clamp(0.0, 1.0), endTime.clamp(0.0, 1.0), curve: Curves.easeOut),
        );
        return Transform.translate(
          offset: offsetTween.evaluate(curve),
          child: Opacity(
            opacity: opacityTween.evaluate(curve),
            child: child,
          ),
        );
      },
      child: TweenAnimationBuilder<double>(
        key: ValueKey<String>('$label-$targetValue'),
        tween: Tween<double>(begin: 0.0, end: targetValue),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          final displayValue = isPercentage ? '${value.toInt()}%' : '${value.toInt()}';
          return StatCard(
            label: label,
            value: displayValue,
            valueColor: valueColor,
          );
        },
      ),
    );
  }

  Widget _buildBottomActions() {
    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        return Transform.translate(
          offset: _actionsOffset.value,
          child: Opacity(
            opacity: _actionsOpacity.value,
            child: child,
          ),
        );
      },
      child: Column(
        children: [
          PrimaryButton(
            label: 'Play Game',
            icon: Icons.play_arrow_rounded,
            onPressed: () {
              context.go(AppRoutes.game);
            },
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'How to Play',
            icon: Icons.info_outline_rounded,
            onPressed: () => showHowToPlaySheet(context),
          ),
        ],
      ),
    );
  }
}
