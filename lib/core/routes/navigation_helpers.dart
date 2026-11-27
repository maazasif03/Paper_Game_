import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';

class NavigationHelper {
  NavigationHelper._();

  static void goToSplash(BuildContext context) {
    context.go(AppRoutes.splash);
  }

  static void goToOnboarding(BuildContext context) {
    context.go(AppRoutes.onboarding);
  }

  static void goToHome(BuildContext context) {
    context.go(AppRoutes.home);
  }

  static void goToGame(BuildContext context) {
    // We push game so we can cleanly pop back to home with native reverse transitions
    context.push(AppRoutes.game);
  }
  
  static void returnToHome(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }
}
