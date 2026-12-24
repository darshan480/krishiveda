import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_status_banner.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';

/// Multi-role onboarding screen allowing selection of one or more of the 7
/// KRISHIVEDA ecosystem roles.
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  final Set<UserRole> _selectedRoles = <UserRole>{};
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final List<UserRoleAssignment> existing =
        widget.profileController.state.roles;
    if (existing.isNotEmpty) {
      _selectedRoles.addAll(existing.map((UserRoleAssignment r) => r.role));
    } else {
      final UserRole? primary = widget.profileController.state.user?.primaryRole;
      if (primary != null) {
        _selectedRoles.add(primary);
      }
    }
  }

  Future<void> _continue() async {
    if (_selectedRoles.isEmpty) {
      setState(() {
        _validationError = 'Please select at least one role to continue.';
      });
      return;
    }

    setState(() => _validationError = null);
    final List<UserRole> ordered = UserRole.values
        .where(_selectedRoles.contains)
        .toList();
    final bool ok = await widget.profileController.saveRoles(
      ordered,
      activeRole: ordered.first,
    );
    if (!mounted || !ok) {
      return;
    }

    final String nextRoute = widget.profileController.state.needsProfileSetup
        ? AppRoutes.profileSetup
        : AppRoutes.authenticatedHome;
    Navigator.of(context).pushNamedAndRemoveUntil(
      nextRoute,
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Select Your Roles')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.profileController,
          builder: (BuildContext context, _) {
            final ProfileState state = widget.profileController.state;
            return Column(
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: <Widget>[
                      Text(
                        'How do you participate in KRISHIVEDA?',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Select one or more roles. You can add, switch, or manage roles anytime.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      if (_validationError != null ||
                          state.errorMessage != null) ...<Widget>[
                        const SizedBox(height: 12),
                        AuthStatusBanner(
                          message: _validationError ?? state.errorMessage!,
                          isError: true,
                        ),
                      ],
                      const SizedBox(height: 16),
                      ...UserRole.values.map((UserRole role) {
                        final bool isSelected = _selectedRoles.contains(role);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: state.isLoading
                                ? null
                                : () {
                                    setState(() {
                                      _validationError = null;
                                      if (isSelected) {
                                        _selectedRoles.remove(role);
                                      } else {
                                        _selectedRoles.add(role);
                                      }
                                    });
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primaryContainer
                                        .withValues(alpha: 0.45)
                                    : Theme.of(context).cardTheme.color,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.outlineVariant,
                                  width: isSelected ? 1.8 : 1,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  CircleAvatar(
                                    backgroundColor: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.surfaceContainerHighest,
                                    foregroundColor: isSelected
                                        ? colorScheme.onPrimary
                                        : colorScheme.onSurfaceVariant,
                                    child: Icon(role.icon),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          role.displayName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          role.description,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.outline,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: state.isLoading ? null : _continue,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: state.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Continue'),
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
