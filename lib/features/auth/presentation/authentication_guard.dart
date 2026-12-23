import 'package:flutter/material.dart';

import '../../../app/navigation/app_routes.dart';
import '../domain/auth_state.dart';
import 'auth_controller.dart';

/// Protects authenticated routes from unauthorized access and prevents
/// navigation loops when authentication state transitions.
class AuthenticationGuard extends StatelessWidget {
  const AuthenticationGuard({
    super.key,
    required this.authController,
    required this.child,
  });

  final AuthController authController;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (BuildContext context, _) {
        final AuthState state = authController.state;

        if (state.isAuthenticated) {
          return child;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) {
            return;
          }
          final String targetRoute =
              state.status == AuthStatus.awaitingEmailVerification
                  ? AppRoutes.emailVerification
                  : AppRoutes.welcome;
          final String? currentRoute = ModalRoute.of(context)?.settings.name;
          if (currentRoute != targetRoute) {
            Navigator.of(context).pushNamedAndRemoveUntil(
              targetRoute,
              (Route<dynamic> route) => false,
            );
          }
        });

        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
