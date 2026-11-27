import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppTransitions {
  AppTransitions._();

  static CustomTransitionPage fadeScaleTransition({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 500),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final scaleTween = Tween<double>(begin: 1.0, end: 1.05)
            .chain(CurveTween(curve: Curves.easeInOut));
        final fadeTween = Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut));

        return ScaleTransition(
          scale: secondaryAnimation.drive(scaleTween),
          child: FadeTransition(
            opacity: animation.drive(fadeTween),
            child: child,
          ),
        );
      },
    );
  }

  static CustomTransitionPage slideFadeFromRight({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 380),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final outFade = Tween<double>(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut));
        final outOffset = Tween<double>(begin: 0.0, end: -50.0).chain(CurveTween(curve: Curves.easeOut));
        
        final inFade = Tween<double>(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut));
        final inOffset = Tween<double>(begin: 50.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut));

        return AnimatedBuilder(
          animation: Listenable.merge([animation, secondaryAnimation]),
          builder: (context, child) {
            final outVal = outOffset.evaluate(secondaryAnimation);
            final inVal = inOffset.evaluate(animation);
            return Transform.translate(
              offset: Offset(outVal + inVal, 0),
              child: Opacity(
                opacity: (outFade.evaluate(secondaryAnimation) * inFade.evaluate(animation)).clamp(0.0, 1.0),
                child: child,
              ),
            );
          },
          child: child,
        );
      },
    );
  }

  static CustomTransitionPage slideFadeFromBottom({
    required Widget child,
    required LocalKey key,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionDuration: const Duration(milliseconds: 380),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final outFade = Tween<double>(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut));
        final outOffsetX = Tween<double>(begin: 0.0, end: -20.0).chain(CurveTween(curve: Curves.easeOut));
        
        final inFade = Tween<double>(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut));
        final inOffsetY = Tween<double>(begin: 24.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut));

        return AnimatedBuilder(
          animation: Listenable.merge([animation, secondaryAnimation]),
          builder: (context, child) {
            final outValX = outOffsetX.evaluate(secondaryAnimation);
            final inValY = inOffsetY.evaluate(animation);
            return Transform.translate(
              offset: Offset(outValX, inValY),
              child: Opacity(
                opacity: (outFade.evaluate(secondaryAnimation) * inFade.evaluate(animation)).clamp(0.0, 1.0),
                child: child,
              ),
            );
          },
          child: child,
        );
      },
    );
  }
}
