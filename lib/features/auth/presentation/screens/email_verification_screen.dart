import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../domain/auth_state.dart';
import '../auth_controller.dart';
import '../widgets/auth_status_banner.dart';

/// Email verification instructions screen with resend and status re-check.
class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({
    super.key,
    required this.authController,
    this.profileController,
  });

  final AuthController authController;
  final ProfileController? profileController;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AuthStrings.verifyEmailTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListenableBuilder(
                listenable: authController,
                builder: (BuildContext context, _) {
                  final AuthState state = authController.state;
                  final String email = state.pendingEmail ?? '';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        Icons.mark_email_read_outlined,
                        size: 64,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AuthStrings.verifyEmailTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        email.isEmpty
                            ? AuthStrings.verifyEmailMessage
                            : '${AuthStrings.verifyEmailMessage}\n\n($email)',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                      ),
                      if (state.errorMessage != null) ...<Widget>[
                        const SizedBox(height: 16),
                        AuthStatusBanner(
                          message: state.errorMessage!,
                          isError: true,
                        ),
                      ],
                      if (state.infoMessage != null) ...<Widget>[
                        const SizedBox(height: 16),
                        AuthStatusBanner(message: state.infoMessage!),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: state.isLoading
                            ? null
                            : () async {
                                await authController.initialize();
                                if (!context.mounted) {
                                  return;
                                }
                                if (authController.state.isAuthenticated) {
                                  await profileController?.loadCurrentUser();
                                  if (!context.mounted) return;
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                    AppRoutes.resolvePostAuthRoute(
                                      profileController,
                                    ),
                                    (Route<dynamic> route) => false,
                                  );
                                }
                              },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(AuthStrings.checkVerificationStatus),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: state.isLoading || email.isEmpty
                            ? null
                            : () => authController.resendVerification(email),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(AuthStrings.resendVerification),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: state.isLoading
                            ? null
                            : () async {
                                await authController.signOut();
                                if (!context.mounted) {
                                  return;
                                }
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  AppRoutes.login,
                                  (Route<dynamic> route) => false,
                                );
                              },
                        child: const Text(AuthStrings.backToSignIn),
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
