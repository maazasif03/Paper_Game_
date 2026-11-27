import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/background/animated_background.dart';
import '../../../core/widgets/buttons/primary_button.dart';
import '../../../core/widgets/cards/glass_card.dart';
import '../../../core/widgets/indicators/status_badge.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _heroOpacity;
  late Animation<double> _heroScale;
  late Animation<Offset> _heroOffset;

  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleOffset;

  late Animation<double> _descOpacity;
  late Animation<Offset> _descOffset;

  late Animation<double> _pillsOpacity;
  late Animation<Offset> _pillsOffset;

  late Animation<double> _ctaOpacity;
  late Animation<Offset> _ctaOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _heroOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.30, curve: Curves.easeOut)),
    );
    _heroScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.30, curve: Curves.easeOut)),
    );
    _heroOffset = Tween<Offset>(begin: const Offset(0, 12), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.30, curve: Curves.easeOut)),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.20, 0.45, curve: Curves.easeOut)),
    );
    _titleOffset = Tween<Offset>(begin: const Offset(0, 10), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.20, 0.45, curve: Curves.easeOut)),
    );

    _descOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.30, 0.55, curve: Curves.easeOut)),
    );
    _descOffset = Tween<Offset>(begin: const Offset(0, 8), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.30, 0.55, curve: Curves.easeOut)),
    );

    _pillsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.40, 0.65, curve: Curves.easeOut)),
    );
    _pillsOffset = Tween<Offset>(begin: const Offset(0, 8), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.40, 0.65, curve: Curves.easeOut)),
    );

    _ctaOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.55, 0.80, curve: Curves.easeOut)),
    );
    _ctaOffset = Tween<Offset>(begin: const Offset(0, 10), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.55, 0.80, curve: Curves.easeOut)),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onGetStarted() {
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && _controller.value == 0.0 && !_controller.isCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = 1.0;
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
                final bool isShortScreen = constraints.maxHeight < 600;
                final double heroMaxHeight = isShortScreen ? 200 : 280;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppTheme.spacing.xl,
                    vertical: isShortScreen ? AppTheme.spacing.md : AppTheme.spacing.xl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(height: isShortScreen ? AppTheme.spacing.sm : AppTheme.spacing.xl),

                      AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: _heroOffset.value,
                                child: Transform.scale(
                                  scale: _heroScale.value,
                                  child: Opacity(
                                    opacity: _heroOpacity.value,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: heroMaxHeight, maxWidth: heroMaxHeight),
                              child: GlassCard(
                                padding: EdgeInsets.all(AppTheme.spacing.xl),
                                borderRadius: AppTheme.radii.cardRadius,
                                child: Center(
                                  child: Text(
                                    '✊',
                                    style: TextStyle(
                                      fontSize: isShortScreen ? 75 : 110,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          
                          SizedBox(height: isShortScreen ? AppTheme.spacing.xl : AppTheme.spacing.xxl),
                          
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: _titleOffset.value,
                                child: Opacity(
                                  opacity: _titleOpacity.value,
                                  child: child,
                                ),
                              );
                            },
                            child: Text(
                              'GESTURE BATTLE',
                              textAlign: TextAlign.center,
                              style: AppTheme.text.displayMedium.copyWith(
                                height: 1.1,
                              ),
                            ),
                          ),
                          
                          SizedBox(height: AppTheme.spacing.md),
                          
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: _descOffset.value,
                                child: Opacity(
                                  opacity: _descOpacity.value,
                                  child: child,
                                ),
                              );
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 380),
                              child: Text(
                                'Experience the classic game reinvented with AI. Use your device camera to play Rock Paper Scissors using real hand gestures.',
                                textAlign: TextAlign.center,
                                style: AppTheme.text.bodyLarge,
                              ),
                            ),
                          ),
                          
                          SizedBox(height: isShortScreen ? AppTheme.spacing.lg : AppTheme.spacing.xl),
                          
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: _pillsOffset.value,
                                child: Opacity(
                                  opacity: _pillsOpacity.value,
                                  child: child,
                                ),
                              );
                            },
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: AppTheme.spacing.sm,
                              runSpacing: AppTheme.spacing.sm,
                              children: const [
                                StatusBadge(
                                  label: 'AI Powered',
                                  icon: Icons.psychology,
                                  showDot: false,
                                  statusType: BadgeStatusType.detecting,
                                ),
                                StatusBadge(
                                  label: 'Gesture Control',
                                  icon: Icons.pan_tool_rounded,
                                  showDot: false,
                                  statusType: BadgeStatusType.success,
                                ),
                                StatusBadge(
                                  label: 'Real-time Play',
                                  icon: Icons.bolt_rounded,
                                  showDot: false,
                                  statusType: BadgeStatusType.countdown,
                                ),
                              ],
                            ),
                          ),
                          
                          SizedBox(height: isShortScreen ? AppTheme.spacing.lg : AppTheme.spacing.xxl),
                          
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: _ctaOffset.value,
                                child: Opacity(
                                  opacity: _ctaOpacity.value,
                                  child: child,
                                ),
                              );
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 400),
                              child: PrimaryButton(
                                label: 'GET STARTED',
                                trailingIcon: Icons.arrow_forward_rounded,
                                onPressed: _onGetStarted,
                              ),
                            ),
                          ),
                          
                          SizedBox(height: AppTheme.spacing.md),
                    ],
                  ),
                );
              }
            ),
          ),
        ],
      ),
    );
  }
}
