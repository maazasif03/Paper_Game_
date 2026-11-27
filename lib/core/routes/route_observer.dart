import 'package:flutter/material.dart';

/// Infrastructure hook for future analytics and lifecycle tracking.
class AppRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    // Future: send screen view event to analytics
    debugPrint('AppRouteObserver: didPush ${route.settings.name}');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    // Future: log pop event
    debugPrint('AppRouteObserver: didPop ${route.settings.name}');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    // Future: log replace event
    debugPrint('AppRouteObserver: didReplace ${newRoute?.settings.name}');
  }
}
