import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../data/models/user_model.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';
import '../widgets/profile_avatar.dart';
import 'role_profile_form_screen.dart';

/// Displays common user profile, active role, assigned role badges with
/// verification status, and quick links to edit or manage roles.
class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.editProfile),
          ),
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
          listenable: profileController,
          builder: (BuildContext context, _) {
            final ProfileState state = profileController.state;
            final UserModel? user = state.user;
            if (user == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final String locationSummary = <String?>[
              user.villageOrCity,
              user.district,
              user.state,
            ]
                .where((String? s) => s != null && s.trim().isNotEmpty)
                .join(', ');

            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: <Widget>[
                        ProfileAvatar(
                          fullName: user.fullName,
                          photoPath: user.photoPath,
                          radius: 42,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user.fullName,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (user.email != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            user.email!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                        if (user.phone != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(user.phone!),
                        ],
                        if (locationSummary.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(Icons.location_on_outlined, size: 16),
                              const SizedBox(width: 4),
                              Flexible(child: Text(locationSummary)),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Chip(
                          avatar: Icon(
                            user.profileCompleted
                                ? Icons.verified_user_outlined
                                : Icons.pending_outlined,
                            size: 18,
                          ),
                          label: Text(
                            user.profileCompleted
                                ? 'Profile Complete'
                                : 'Profile Incomplete',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Assigned Roles & Badges',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushNamed(AppRoutes.manageRoles),
                      child: const Text('Manage Roles'),
                    ),
                  ],
                ),
                ...state.roles.map((UserRoleAssignment assignment) {
                  final bool isActive = assignment.role == state.activeRole;
                  final bool hasDetails =
                      state.hasRoleProfile(assignment.role);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(assignment.role.icon)),
                      title: Text(assignment.role.displayName),
                      subtitle: Text(
                        '${assignment.verificationStatus.label} • '
                        '${hasDetails ? 'Role details saved' : 'No role details yet'}',
                      ),
                      trailing: isActive
                          ? Chip(
                              label: const Text('Active'),
                              backgroundColor: colorScheme.primaryContainer,
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => RoleProfileFormScreen(
                            profileController: profileController,
                            role: assignment.role,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.editProfile),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Common Profile'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
