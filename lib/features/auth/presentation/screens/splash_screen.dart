import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/app_brand_mark.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../domain/auth_state.dart';
import '../auth_controller.dart';

/// Branded launch/splash screen that performs session verification and routes
/// users to the appropriate entry screen without loops.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.authController,
    this.profileController,
  });

  final AuthController? authController;
  final ProfileController? profileController;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    final AuthController? controller = widget.authController;
    if (controller != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resolve(controller));
    }
  }

  Future<void> _resolve(AuthController controller) async {
    await controller.initialize();
    if (!mounted || _navigated) {
      return;
    }

    final AuthState state = controller.state;
    final String nextRoute;
    if (state.isAuthenticated) {
      await widget.profileController?.loadCurrentUser();
      if (!mounted || _navigated) return;
      nextRoute = AppRoutes.resolvePostAuthRoute(widget.profileController);
    } else if (state.status == AuthStatus.awaitingEmailVerification) {
      nextRoute = AppRoutes.emailVerification;
    } else {
      nextRoute = AppRoutes.welcome;
    }

    _navigated = true;
    Navigator.of(context).pushNamedAndRemoveUntil(
      nextRoute,
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const AppBrandMark(size: 96),
                const SizedBox(height: 24),
                Text(
                  AppConstants.appName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppConstants.appTagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                if (widget.authController != null) ...<Widget>[
                  const SizedBox(height: 32),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
