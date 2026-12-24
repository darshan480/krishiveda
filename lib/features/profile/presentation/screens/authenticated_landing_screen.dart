import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../data/models/user_model.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';
import '../widgets/profile_avatar.dart';

/// Post-onboarding authenticated landing screen until full dashboards in Phase 4.
class AuthenticatedLandingScreen extends StatefulWidget {
  const AuthenticatedLandingScreen({
    super.key,
    required this.authController,
    required this.profileController,
  });

  final AuthController authController;
  final ProfileController profileController;

  @override
  State<AuthenticatedLandingScreen> createState() =>
      _AuthenticatedLandingScreenState();
}

class _AuthenticatedLandingScreenState
    extends State<AuthenticatedLandingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.profileController.state.user == null) {
        widget.profileController.loadCurrentUser();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: <Widget>[
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            widget.authController,
            widget.profileController,
          ]),
          builder: (BuildContext context, _) {
            final AuthState authState = widget.authController.state;
            final ProfileState profileState = widget.profileController.state;
            final UserModel? user = profileState.user ?? authState.localUser;

            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: <Widget>[
                        Align(
                          alignment: Alignment.centerRight,
                          child: Chip(
                            avatar: Icon(
                              authState.isOfflineSession
                                  ? Icons.cloud_off_rounded
                                  : Icons.cloud_done_rounded,
                              size: 16,
                            ),
                            label: Text(
                              authState.isOfflineSession
                                  ? AuthStrings.offlineSessionBadge
                                  : AuthStrings.onlineSessionBadge,
                            ),
                          ),
                        ),
                        ProfileAvatar(
                          fullName: user?.fullName ?? 'KRISHIVEDA',
                          photoPath: user?.photoPath,
                          radius: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Welcome, ${user?.fullName ?? 'Farmer'}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Chip(
                          avatar: Icon(profileState.activeRole.icon, size: 18),
                          label: Text(
                            'Active Role: ${profileState.activeRole.displayName}',
                          ),
                          backgroundColor: colorScheme.primaryContainer,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your multi-role profile is saved locally. Full farm, crop, and AI dashboards arrive in Phase 4.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.person_outline_rounded),
                        title: const Text('My Profile'),
                        subtitle: const Text(
                          'View profile photo, details, and role badges',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.myProfile),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('Manage Roles'),
                        subtitle: Text(
                          '${profileState.roles.length} role(s) assigned',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.manageRoles),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: const Text('Settings & Preferences'),
                        subtitle: const Text(
                          'Language, theme, active role, and alerts',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.settings),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: authState.isLoading
                      ? null
                      : () async {
                          await widget.authController.signOut();
                          widget.profileController.clear();
                          if (!context.mounted) return;
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.welcome,
                            (Route<dynamic> route) => false,
                          );
                        },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(AuthStrings.signOut),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
