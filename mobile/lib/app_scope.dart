import 'package:flutter/widgets.dart';

import 'api/api_client.dart';

/// Makes the [ApiClient] (and whether the viewer is a guest) available below.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.api,
    required this.isGuest,
    required this.onSignInRequested,
    required super.child,
  });

  final ApiClient api;
  final bool isGuest;

  /// Leaves guest browsing and returns to the sign-in screen.
  final VoidCallback onSignInRequested;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) =>
      old.api != api || old.isGuest != isGuest;
}
