import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/background/animated_background.dart';
import '../../../core/widgets/branding/logo_widget.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleOffset;
  late Animation<double> _subtitleOpacity;
  late Animation<Offset> _subtitleOffset;
  late Animation<double> _progressWidth;
  late Animation<double> _progressOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    _logoScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.25, curve: Curves.easeOutBack)),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.25, curve: Curves.easeOut)),
    );

    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.25, 0.45, curve: Curves.easeOut)),
    );
    _titleOffset = Tween<Offset>(begin: const Offset(0, 10), end: Offset.zero)
        .animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.25, 0.45, curve: Curves.easeOut)),
    );

    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.35, 0.55, curve: Curves.easeOut)),
    );
    _subtitleOffset = Tween<Offset>(begin: const Offset(0, 8), end: Offset.zero)
        .animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.35, 0.55, curve: Curves.easeOut)),
    );

    _progressOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.40, 0.50, curve: Curves.easeIn)),
    );
    _progressWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.40, 0.90, curve: Curves.easeInOut)),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          context.go(AppRoutes.onboarding);
        }
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && _controller.value == 0.0 && !_controller.isCompleted) {
      // Advance immediately to end if reduced motion is enabled
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
           _controller.value = 1.0;
           // the status listener will fire and navigate
        }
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
                // Use LayoutBuilder for responsive constraints
                final double maxProgressWidth = 
                    (constraints.maxWidth * 0.6).clamp(160.0, 220.0);
                    
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(flex: 3),
                      
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _logoScale.value,
                            child: Opacity(
                              opacity: _logoOpacity.value,
                              child: child,
                            ),
                          );
                        },
                        child: const LogoWidget(
                          size: 110.0,
                          iconSize: 55.0,
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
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
                          style: AppTheme.text.displaySmall,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: _subtitleOffset.value,
                            child: Opacity(
                              opacity: _subtitleOpacity.value,
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          'AI ROCK PAPER SCISSORS',
                          style: AppTheme.text.caption.copyWith(
                            color: AppTheme.colors.textSecondary,
                            letterSpacing: 1.2, // ~0.12em of 10px
                          ),
                        ),
                      ),
                      
                      const Spacer(flex: 2),
                      
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _progressOpacity.value,
                            child: Column(
                              children: [
                                Container(
                                  width: maxProgressWidth,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppTheme.glass.white8,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    width: maxProgressWidth * _progressWidth.value,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      gradient: AppTheme.gradients.primary,
                                      borderRadius: BorderRadius.circular(2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.colors.accent.withAlpha(100),
                                          blurRadius: 8,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'INITIALIZING AI...',
                                  style: AppTheme.text.captionTight,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      
                      const Spacer(flex: 1),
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
