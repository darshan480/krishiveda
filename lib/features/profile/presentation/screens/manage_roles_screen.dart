import 'package:flutter/material.dart';

import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_status_banner.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';
import 'role_profile_form_screen.dart';

/// Allows users to add/remove roles safely, switch active role, view badges,
/// and edit role-specific profiles.
class ManageRolesScreen extends StatelessWidget {
  const ManageRolesScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Roles')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: profileController,
          builder: (BuildContext context, _) {
            final ProfileState state = profileController.state;
            final Set<UserRole> assigned =
                state.roles.map((UserRoleAssignment r) => r.role).toSet();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                if (state.errorMessage != null) ...<Widget>[
                  AuthStatusBanner(message: state.errorMessage!, isError: true),
                  const SizedBox(height: 12),
                ],
                if (state.infoMessage != null) ...<Widget>[
                  AuthStatusBanner(message: state.infoMessage!),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Your Active & Assigned Roles',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                ...state.roles.map((UserRoleAssignment assignment) {
                  final UserRole role = assignment.role;
                  final bool isActive = role == state.activeRole;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(role.icon, color: colorScheme.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  role.displayName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Chip(
                                label: Text(assignment.verificationStatus.label),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              if (!isActive)
                                OutlinedButton(
                                  onPressed: state.isLoading
                                      ? null
                                      : () => profileController
                                          .switchActiveRole(role),
                                  child: const Text('Set Active'),
                                )
                              else
                                Chip(
                                  avatar: const Icon(
                                    Icons.check_circle,
                                    size: 16,
                                  ),
                                  label: const Text('Active Role'),
                                ),
                              OutlinedButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => RoleProfileFormScreen(
                                      profileController: profileController,
                                      role: role,
                                    ),
                                  ),
                                ),
                                child: const Text('Edit Role Profile'),
                              ),
                              if (state.roles.length > 1)
                                TextButton(
                                  onPressed: state.isLoading
                                      ? null
                                      : () =>
                                          profileController.removeRole(role),
                                  child: const Text('Remove'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 20),
                Text(
                  'Add Another Role',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                ...UserRole.values
                    .where((UserRole r) => !assigned.contains(r))
                    .map(
                      (UserRole role) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(role.icon),
                          title: Text(role.displayName),
                          subtitle: Text(role.description),
                          trailing: FilledButton.tonal(
                            onPressed: state.isLoading
                                ? null
                                : () => profileController.saveRoles(
                                      <UserRole>[...assigned, role],
                                      activeRole: state.activeRole,
                                    ),
                            child: const Text('Add'),
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
