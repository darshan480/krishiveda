import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../domain/auth_state.dart';
import '../auth_controller.dart';

/// Minimal authenticated placeholder screen confirming restored local profile,
/// roles, and online/offline session state before Phase 3B dashboards.
class AuthenticatedPlaceholderScreen extends StatelessWidget {
  const AuthenticatedPlaceholderScreen({
    super.key,
    required this.authController,
  });

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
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
                  final UserModel? user = state.localUser;
                  final List<UserRole> roles = state.roles
                      .map((UserRoleAssignment r) => r.role)
                      .toList();

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Align(
                            alignment: Alignment.center,
                            child: Chip(
                              avatar: Icon(
                                state.isOfflineSession
                                    ? Icons.cloud_off_rounded
                                    : Icons.cloud_done_rounded,
                                size: 18,
                              ),
                              label: Text(
                                state.isOfflineSession
                                    ? AuthStrings.offlineSessionBadge
                                    : AuthStrings.onlineSessionBadge,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            user?.fullName ?? AuthStrings.placeholderTitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (state.session?.user.email != null) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              state.session!.user.email,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: roles
                                .map(
                                  (UserRole role) => Chip(
                                    label: Text(role.displayName),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AuthStrings.placeholderSubtitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                          ),
                          const SizedBox(height: 24),
                          OutlinedButton.icon(
                            onPressed: state.isLoading
                                ? null
                                : () async {
                                    await authController.signOut();
                                    if (!context.mounted) {
                                      return;
                                    }
                                    Navigator.of(context)
                                        .pushNamedAndRemoveUntil(
                                      AppRoutes.welcome,
                                      (Route<dynamic> route) => false,
                                    );
                                  },
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text(AuthStrings.signOut),
                          ),
                        ],
                      ),
                    ),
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
