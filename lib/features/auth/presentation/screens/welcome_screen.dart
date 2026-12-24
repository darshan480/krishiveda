import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../shared/widgets/app_brand_mark.dart';
import '../auth_controller.dart';
import '../widgets/auth_status_banner.dart';

/// Entry welcome screen presenting KRISHIVEDA's sign-in and registration paths.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.authController});

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListenableBuilder(
                listenable: authController,
                builder: (BuildContext context, _) {
                  final String? error = authController.state.errorMessage;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Center(child: AppBrandMark(size: 88)),
                      const SizedBox(height: 20),
                      Text(
                        AppConstants.appName,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AuthStrings.welcomeHeadline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AuthStrings.welcomeSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      if (!authController.isSupabaseConfigured) ...<Widget>[
                        const SizedBox(height: 20),
                        const AuthStatusBanner(
                          message: AuthStrings.configMissingBanner,
                          isWarning: true,
                        ),
                      ],
                      if (error != null) ...<Widget>[
                        const SizedBox(height: 16),
                        AuthStatusBanner(message: error, isError: true),
                      ],
                      const SizedBox(height: 32),
                      FilledButton(
                        onPressed: () {
                          authController.clearMessages();
                          Navigator.of(context).pushNamed(AppRoutes.login);
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(AuthStrings.signIn),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          authController.clearMessages();
                          Navigator.of(context).pushNamed(AppRoutes.register);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(AuthStrings.createAccount),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
